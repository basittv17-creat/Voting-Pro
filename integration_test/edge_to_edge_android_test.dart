import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart' as app;
import 'package:voting_pro/services/face_centering.dart';

/// Runs on Android 15 and 16 in both navigation modes. Uses the actual view
/// metrics reported by Android, not fake padding from a widget test.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bundled Android face detector reports no face in a blank photo',
      (tester) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const Color(0xff808080), BlendMode.src);
    final picture = recorder.endRecording();
    final image = await picture.toImage(640, 480);
    try {
      expect(await const AndroidFaceCenteringDetector().detect(image), isEmpty);
    } finally {
      image.dispose();
      picture.dispose();
    }
  });

  testWidgets('Android tutorial claim cannot succeed twice', (tester) async {
    const channel = MethodChannel('voting_pro/tutorial_launch');
    expect(await channel.invokeMethod<bool>('claimFreshInstall'), isA<bool>());
    expect(await channel.invokeMethod<bool>('claimFreshInstall'), isFalse);
  });

  testWidgets('editor and drawer stay inside actual Android system bars',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await app.runVotingPro(automaticGuide: false);
    await tester.pumpAndSettle();

    final media = MediaQueryData.fromView(tester.view);
    expect(media.viewPadding.top, greaterThan(0));
    expect(media.viewPadding.bottom, greaterThan(0));
    final safe = Rect.fromLTRB(
      media.padding.left,
      media.padding.top,
      media.size.width - media.padding.right,
      media.size.height - media.padding.bottom,
    );
    debugPrint('ANDROID_SAFE_SCREEN=$safe SIZE=${media.size}');

    void check(String key) {
      final finder = find.byKey(ValueKey(key));
      expect(finder, findsOneWidget);
      final rect = tester.getRect(finder);
      const tolerance = 1.0;
      expect(rect.left, greaterThanOrEqualTo(safe.left - tolerance));
      expect(rect.top, greaterThanOrEqualTo(safe.top - tolerance));
      expect(rect.right, lessThanOrEqualTo(safe.right + tolerance));
      expect(rect.bottom, lessThanOrEqualTo(safe.bottom + tolerance));
    }

    check('editor-safe-content');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    check('settings-safe-content');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
