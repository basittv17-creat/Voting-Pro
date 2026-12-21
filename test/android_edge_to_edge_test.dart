import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/bg_remover_page.dart';
import 'package:voting_pro/widgets/system_bar_style.dart';

void main() {
  test('all generated Android hosts apply the edge-to-edge configuration', () {
    for (final name in [
      'flutter-build',
      'android-ui-smoke',
      'check-delete-overlay-fix',
      'android-edge-to-edge',
    ]) {
      final workflow = File('.github/workflows/$name.yml').readAsStringSync();
      final generate =
          workflow.indexOf('flutter create . --platforms=android,web');
      final configure =
          workflow.indexOf('python3 scripts/configure_android_edge_to_edge.py');
      expect(generate, greaterThanOrEqualTo(0));
      expect(configure, greaterThan(generate));
    }
    final script =
        File('scripts/configure_android_edge_to_edge.py').readAsStringSync();
    expect(script, contains('WindowCompat.enableEdgeToEdge(window)'));
    expect(script, contains('androidx.core:core:1.17.0'));
  });

  testWidgets('splash content avoids status, navigation and cutout insets',
      (tester) async {
    tester.view.padding =
        const FakeViewPadding(top: 44, bottom: 30, left: 16, right: 16);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(const PosterApp());
    final safeArea = find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(SafeArea),
    );
    expect(safeArea, findsOneWidget);
    final rect = tester.getRect(
        find.descendant(of: safeArea, matching: find.byType(Center)).first);
    final ratio = tester.view.devicePixelRatio;
    const double layoutTolerance = 1e-6;
    expect(rect.top, closeTo(44 / ratio, layoutTolerance));
    expect(
        rect.bottom,
        closeTo(
            (tester.view.physicalSize.height - 30) / ratio, layoutTolerance));
    expect(rect.left, closeTo(16 / ratio, layoutTolerance));
    expect(
        rect.right,
        closeTo(
            (tester.view.physicalSize.width - 16) / ratio, layoutTolerance));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('only icon brightness is requested from Flutter system bars', () {
    expect(votingProSystemBarStyle.statusBarColor, isNull);
    expect(votingProSystemBarStyle.systemNavigationBarColor, isNull);
    expect(votingProSystemBarStyle.systemNavigationBarDividerColor, isNull);
    expect(votingProSystemBarStyle.systemStatusBarContrastEnforced, isNull);
    expect(votingProSystemBarStyle.systemNavigationBarContrastEnforced, isNull);
    expect(votingProSystemBarStyle.statusBarIconBrightness, Brightness.light);
    expect(
      votingProSystemBarStyle.systemNavigationBarIconBrightness,
      Brightness.light,
    );
    final activity = File(
      'scripts/android_update/MainActivity.kt',
    ).readAsStringSync();
    expect(
      activity.indexOf('WindowCompat.enableEdgeToEdge(window)'),
      greaterThan(activity.indexOf('super.onCreate(savedInstanceState)')),
    );
    expect(activity, isNot(contains('setStatusBarColor')));
    expect(activity, isNot(contains('setNavigationBarColor')));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, isNot(contains('SystemUiOverlayStyle.light')));
    expect(main, isNot(contains('SystemChrome.setEnabledSystemUIMode')));
  });

  testWidgets('editor and settings avoid all four system insets',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(420, 780);
    tester.view.devicePixelRatio = 1;
    tester.view.padding =
        const FakeViewPadding(top: 44, bottom: 30, left: 16, right: 16);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);

    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    void check(String key) {
      final rect = tester.getRect(find.byKey(ValueKey(key)));
      expect(rect.top, greaterThanOrEqualTo(44));
      expect(rect.bottom, lessThanOrEqualTo(750));
      expect(rect.left, greaterThanOrEqualTo(16));
      expect(rect.right, lessThanOrEqualTo(404));
    }

    check('editor-safe-content');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    check('settings-safe-content');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('full-screen background editor uses icon-only bar style',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BackgroundRemoverPage(
          initialPhotoA: null,
          initialPhotoB: null,
          onApply: (_, __) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.systemOverlayStyle, votingProSystemBarStyle);
    expect(
      find.byKey(const ValueKey('bg-remover-safe-content')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('release 6.0 keeps the numeric Android version code at six', () {
    final manifest = File('pubspec.yaml').readAsStringSync();
    expect(manifest, contains('version: 6.0.0+6'));
    final script =
        File('scripts/configure_android_edge_to_edge.py').readAsStringSync();
    expect(script, contains('if (flutter.versionName == "6.0.0") "6.0"'));
    final release =
        File('.github/workflows/flutter-build.yml').readAsStringSync();
    expect(release, contains(r'VERSION_NAME="6.0"'));
  });
}
