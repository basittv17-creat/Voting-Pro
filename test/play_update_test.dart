import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/services/play_update.dart';
import 'package:voting_pro/widgets/play_update_banner.dart';

class _FakePlay implements PlayUpdateClient {
  final stream = StreamController<PlayUpdateInfo>.broadcast(sync: true);
  PlayUpdateInfo next = const PlayUpdateInfo(PlayUpdateStatus.available, 7);
  bool fail = false;
  int checks = 0;
  int starts = 0;
  int installs = 0;
  int storeOpens = 0;

  @override
  Stream<PlayUpdateInfo> get events => stream.stream;

  @override
  Future<PlayUpdateInfo> check() async {
    checks++;
    if (fail) throw StateError('offline');
    return next;
  }

  @override
  Future<PlayUpdateInfo> start() async {
    starts++;
    return const PlayUpdateInfo(PlayUpdateStatus.pending, 7);
  }

  @override
  Future<void> complete() async {
    installs++;
  }

  @override
  Future<void> openStore() async {
    storeOpens++;
  }
}

void main() {
  test('normal check, minimize, new version and explicit install', () async {
    final play = _FakePlay();
    final controller = PlayUpdateController(play);
    await controller.check();
    expect(controller.info.status, PlayUpdateStatus.available);
    expect(play.starts, 0);
    controller.setMinimized(true);
    await controller.check();
    expect(controller.minimized, isTrue);
    play.next = const PlayUpdateInfo(PlayUpdateStatus.available, 8);
    await controller.check();
    expect(controller.minimized, isFalse);
    await controller.start();
    expect(play.starts, 1);
    expect(await controller.complete(), isFalse);
    play.stream.add(const PlayUpdateInfo(PlayUpdateStatus.downloaded));
    expect(controller.info.status, PlayUpdateStatus.downloaded);
    expect(play.installs, 0);
    expect(await controller.complete(), isTrue);
    expect(play.installs, 1);
    controller.dispose();
    await play.stream.close();
  });

  test('offline checks are silent and keep downloaded updates', () async {
    final play = _FakePlay()..fail = true;
    final controller = PlayUpdateController(play);
    await controller.check();
    expect(controller.info.visible, isFalse);
    play.stream.add(const PlayUpdateInfo(PlayUpdateStatus.downloaded, 7));
    await controller.check();
    expect(controller.info.status, PlayUpdateStatus.downloaded);
    expect(play.installs, 0);
    controller.dispose();
    await play.stream.close();
  });

  testWidgets('banner minimizes without starting an update', (tester) async {
    final play = _FakePlay();
    final controller = PlayUpdateController(play);
    await controller.check();
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayUpdateBanner(
            controller: controller,
            onUpdate: () => actions++,
          ),
        ),
      ),
    );
    expect(find.text('New update available'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('play-update-later')));
    await tester.pump();
    expect(find.byKey(const ValueKey('play-update-minimized')), findsOneWidget);
    expect(actions, 0);
    await tester.tap(find.byKey(const ValueKey('play-update-minimized')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play-update-action')));
    expect(actions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    await play.stream.close();
  });

  testWidgets('Settings starts the optional Play flow', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final play = _FakePlay();
    await tester.pumpWidget(MaterialApp(home: Editor(updateClient: play)));
    await tester.pumpAndSettle();
    expect(play.starts, 0);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final update = find.text('Update App');
    await tester.ensureVisible(update);
    await tester.tap(update);
    // The pending state intentionally has an indeterminate spinner.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(play.starts, 1);
    expect(play.installs, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await play.stream.close();
  });

  test('update labels are translated in Urdu and Hindi', () {
    final old = AppLanguage.current;
    addTearDown(() => AppLanguage.current = old);
    for (final language in ['ur', 'hi']) {
      AppLanguage.current = language;
      for (final label in [
        'Update App',
        'New update available',
        'Minimize update',
        'Install & restart',
      ]) {
        expect(AppLanguage.tr(label), isNot(label));
      }
    }
  });

  test('release build configures Play and one privacy source', () {
    final script =
        File('scripts/configure_android_edge_to_edge.py').readAsStringSync();
    expect(script, contains('com.google.android.play:app-update:2.1.0'));
    expect(script, contains('android.permission.INTERNET'));
    expect(script, contains('android.permission.ACCESS_NETWORK_STATE'));
    final bridge = File(
      'scripts/android_update/VotingProUpdateBridge.kt',
    ).readAsStringSync();
    expect(bridge, contains('AppUpdateType.FLEXIBLE'));
    expect(bridge, isNot(contains('AppUpdateType.IMMEDIATE')));
    final workflow =
        File('.github/workflows/flutter-build.yml').readAsStringSync();
    const policyCopy =
        'cp docs/privacy-policy.html build/web/privacy-policy.html';
    expect(workflow, contains(policyCopy));
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('- docs/privacy-policy.html'));
  });
}
