import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/main.dart';

void main() {
  test('all generated Android hosts apply the edge-to-edge configuration', () {
    for (final name in [
      'flutter-build',
      'android-ui-smoke',
      'check-delete-overlay-fix',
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
}
