import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';

const _projectKey = 'voting_pro_project_v1';
const _backupKey = 'voting_pro_project_backup_v1';

class _UnavailableProjectDirectory extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async {
    throw StateError('Project directory unavailable');
  }
}

void main() {
  testWidgets(
    'invalid overlay slots preserve the surviving text and its styles',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        _projectKey: jsonEncode({
          'overlays': ['First', 42, 'Surviving'],
          'textOverlayIds': [0, 2, 99],
          'stickerOverlayIds': [1, 2],
          'textColors': {'2': 0xff00ff00},
          'textScales': {'2': 1.5},
          'boldTextOverlayIds': [2],
        }),
      });
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(Editor)) as dynamic;
      expect(state.overlays, ['First', 'Surviving']);
      expect(state.textOverlayIds, {0, 1});
      expect(state.stickerOverlayIds, isEmpty);
      expect(state.textColors[1], const Color(0xff00ff00));
      expect(state.textScales[1], 1.5);
      expect(state.boldTextOverlayIds, {1});
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('damaged fields do not discard valid saved poster content', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      _projectKey: jsonEncode({
        'overlays': ['Keep this poster'],
        'textOverlayIds': [0, 'bad-index', 99],
        'background': 'not-a-color',
        'frameWidth': 'wide',
        'canvasRatio': 0,
        'tagraStickerOverlays': [
          {'asset': 42},
        ],
        'letterOverlays': [
          {'asset': '../unknown.png', 'sideA': true},
        ],
        'photoScales': {'a': 'invalid-scale'},
        'vsScale': 'large',
        'selectedReadyMadeTemplate': 7,
        'selectedASideLabel': 'assets/label_bars/a_side/not-installed.png',
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(find.text('Keep this poster'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Cleanup failure does not prevent restoring saved text', (
    tester,
  ) async {
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _UnavailableProjectDirectory();
    addTearDown(() => PathProviderPlatform.instance = previous);

    SharedPreferences.setMockInitialValues({
      _projectKey: jsonEncode({
        'imageA': '/not-present/image-a.png',
        'overlays': ['Keep this poster'],
        'textOverlayIds': [0],
      }),
    });

    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(find.text('Keep this poster'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('An unreadable project is preserved when the app pauses', (
    tester,
  ) async {
    final primary = jsonEncode({
      'version': 2,
      'overlays': ['Keep this poster'],
    });
    const backup = '{incomplete-backup';
    SharedPreferences.setMockInitialValues({
      _projectKey: primary,
      _backupKey: backup,
    });

    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    // The recovery snackbar is temporary; the autosave warning must remain.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(
      find.text('Autosave is off. Export your poster before leaving.'),
      findsOneWidget,
    );
    final editor = tester.state(find.byType(Editor)) as WidgetsBindingObserver;
    editor.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_projectKey), primary);
    expect(prefs.getString(_backupKey), backup);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'corrupt current snapshot recovers the previous durable snapshot',
    (tester) async {
      final backup = jsonEncode({
        'overlays': ['Recovered poster'],
        'textOverlayIds': [0],
      });
      SharedPreferences.setMockInitialValues({
        _projectKey: '{broken-json',
        _backupKey: backup,
      });
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      expect(find.text('Recovered poster'), findsOneWidget);
      expect(
        find.text('Autosave is off. Export your poster before leaving.'),
        findsNothing,
      );
      final prefs = await SharedPreferences.getInstance();
      final restored =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      expect(restored['overlays'], ['Recovered poster']);
      expect(tester.takeException(), isNull);
      final canonical = prefs.getString(_projectKey)!;
      await tester.pumpWidget(const SizedBox.shrink());

      // Real backups already contain every saved field. Recovery still has to
      // write the primary when regenerating that backup produces identical JSON.
      await prefs.setString(_backupKey, canonical);
      await prefs.setString(_projectKey, '{broken-again');
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      expect(find.text('Recovered poster'), findsOneWidget);
      expect(jsonDecode(prefs.getString(_projectKey)!), jsonDecode(canonical));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
