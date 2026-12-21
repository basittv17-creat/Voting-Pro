import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart' as voting_pro;
import 'package:voting_pro/widgets/premium_text_editor_panel.dart';
import 'package:voting_pro/widgets/advanced_text_overlay.dart';
import 'package:voting_pro/widgets/text_background_plate.dart';
import 'package:voting_pro/widgets/scaled_overlay.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Text mode replaces the original toolbar on Android', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('voting_pro_project_v1');
    await preferences.remove('voting_pro_project_backup_v1');
    await voting_pro.runVotingPro(automaticGuide: false);
    await tester.pumpAndSettle();

    final main = find.byKey(const PageStorageKey('main-toolbar'));
    final text = find.byKey(const ValueKey('text-toolbar'));
    final tools = find.byKey(const ValueKey('text-tool-scroll'));
    final panel = find.byType(PremiumTextEditorPanel);
    final poster = find.byType(Screenshot);

    Finder action(Finder toolbar, String label) =>
        find.descendant(of: toolbar, matching: find.text(label));

    Future<void> settle() => tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 30),
        );

    // Android IME and route transitions may continue after pumpAndSettle
    // returns. Never send a tap through a modal barrier or clipped toolbar.
    Future<void> tap(Finder target) async {
      for (var attempt = 0; attempt < 60; attempt++) {
        if (target.evaluate().length == 1) {
          if (target.hitTestable().evaluate().isEmpty) {
            await Scrollable.ensureVisible(
              tester.element(target),
              alignment: 0.5,
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          final visible = target.hitTestable();
          if (visible.evaluate().length == 1) {
            await tester.tap(visible);
            await settle();
            return;
          }
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      fail('Android control never became hit-testable: $target');
    }

    Future<void> waitForTextDialogToClose() async {
      final dialog = find.byType(AlertDialog, skipOffstage: false);
      for (var attempt = 0; attempt < 60; attempt++) {
        if (dialog.evaluate().isEmpty &&
            tester.view.viewInsets.bottom == 0 &&
            find.text('Vote  ووٹ  वोट').evaluate().length == 1) {
          return;
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(dialog, findsNothing, reason: 'Add Text dialog must close');
      expect(tester.view.viewInsets.bottom, 0,
          reason: 'Android keyboard must finish closing');
      expect(find.text('Vote  ووٹ  वोट'), findsOneWidget,
          reason: 'The entered text must be committed to the poster');
    }

    Future<void> capture(String name) async {
      // Allow the Android surface to present the scrolled frame and clear
      // Flutter's transient test-pointer crosshair.
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await binding.takeScreenshot(name);
    }

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    // The first native screenshot settles Android's converted surface and
    // its final viewport metrics. Measure the fixed toolbar slot afterwards.
    await capture('text-01-main');
    await tester.pumpAndSettle();
    final bounds = tester.getRect(main);
    final view = tester.view;
    double bottomGap(Rect rect) =>
        view.physicalSize.height / view.devicePixelRatio -
        view.viewInsets.bottom / view.devicePixelRatio -
        rect.bottom;
    final mainBottomGap = bottomGap(bounds);

    void expectToolbarSlot(Finder toolbar) {
      final actual = tester.getRect(toolbar);
      expect(actual.left, closeTo(bounds.left, 1));
      expect(actual.width, closeTo(bounds.width, 1));
      expect(actual.height, closeTo(bounds.height, 1));
      expect(bottomGap(actual), closeTo(mainBottomGap, 1));
    }

    await tap(action(main, 'Text'));
    expect(main, findsNothing);
    expect(panel, findsNothing);
    expectToolbarSlot(text);
    final textBounds = tester.getRect(text);
    final back = action(text, 'Back');
    final backBounds = tester.getRect(back);

    void expectBackSlot(Finder toolbar) {
      final toolbarRect = tester.getRect(toolbar);
      final actual = tester.getRect(back);
      expect(actual.left - toolbarRect.left,
          closeTo(backBounds.left - textBounds.left, 1));
      expect(actual.top - toolbarRect.top,
          closeTo(backBounds.top - textBounds.top, 1));
      expect(actual.width, closeTo(backBounds.width, 1));
      expect(actual.height, closeTo(backBounds.height, 1));
    }
    expect(backBounds.right, lessThanOrEqualTo(tester.getRect(tools).left));
    expect(action(text, 'More'), findsNothing);
    expect(action(text, 'Color Palette'), findsOneWidget);
    await capture('text-02-toolbar');

    await tap(action(text, 'Add Text'));
    await tester.enterText(find.byType(TextField), 'Vote  ووٹ  वोट');
    await settle();
    final add = find.widgetWithText(FilledButton, 'Add');
    expect(tester.widget<FilledButton>(add).onPressed, isNotNull);
    await tap(add);
    await waitForTextDialogToClose();
    expect(find.byType(AdvancedTextOverlay), findsOneWidget);
    expectToolbarSlot(text);

    for (final (label, section, file) in [
      ('Color', TextToolSection.color, 'text-03-color'),
      ('Glow', TextToolSection.glow, 'text-04-glow'),
      ('Style', TextToolSection.style, 'text-05-style'),
    ]) {
      await tap(action(text, label));
      expect(panel, findsOneWidget);
      expect(tester.widget<PremiumTextEditorPanel>(panel).section, section);
      expect(
        tester.getRect(panel).top,
        greaterThanOrEqualTo(tester.getRect(poster).bottom),
      );
      expectToolbarSlot(text);
      expectBackSlot(text);
      await capture(file);
    }

    await tap(find.descendant(of: panel, matching: find.byTooltip('Close')));
    expect(panel, findsNothing);

    // The former More-only Color Palette now opens the existing color studio
    // directly from the SAME bottom Text toolbar, without another toolbar.
    await tap(action(text, 'Color Palette'));
    expect(panel, findsNothing);
    expect(find.text('Text Color Studio'), findsOneWidget);
    expectToolbarSlot(text);
    expectBackSlot(text);
    await capture('text-06-direct-color-palette');
    await tap(find.byTooltip('Close'));
    expect(find.text('Text Color Studio'), findsNothing);

    await tap(action(text, 'Undo Text'));
    expect(find.text('Vote  ووٹ  वोट'), findsNothing);
    await tap(action(text, 'Redo Text'));
    expect(find.text('Vote  ووٹ  वोट'), findsOneWidget);
    await capture('text-06-history');

    final overlay = find.byType(AdvancedTextOverlay);
    await capture('text-10-background-off');
    await tap(action(text, 'Text Background'));
    final bgTools = find.byKey(const ValueKey('text-background-toolbar'));
    expect(text, findsNothing);
    expectToolbarSlot(bgTools);
    await tap(find.byTooltip('Color #00DB52'));
    expect(find.descendant(of: poster, matching: find.byType(TextBackgroundPlate)), findsOneWidget);
    await capture('text-11-background-swatch');

    await tap(action(bgTools, 'Advanced Backgrounds'));
    await tap(find.text('Royal Gold'));
    expect(tester.widget<AdvancedTextOverlay>(overlay).backgroundDesign,
        'Royal Gold');
    expectToolbarSlot(bgTools);
    await capture('text-12-premium-backgrounds');
    for (final (tab, control, screenshot) in [
      ('Border', 'Border width', 'text-15-background-border'),
      ('Shadow Blur', 'Shadow blur', 'text-16-background-shadow'),
      ('Opacity', 'Background opacity', 'text-17-background-opacity'),
    ]) {
      await tap(action(bgTools, tab));
      final slider = find.byKey(ValueKey('background-slider-$control'));
      final before = tester.widget<Slider>(slider).value;
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getTopLeft(slider) + Offset(tester.getSize(slider).width * .7, 22),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value, isNot(before));
      expectToolbarSlot(bgTools);
      await capture(screenshot);
    }
    await tap(action(bgTools, 'Gradient'));
    await capture('text-18-background-gradient');
    await tap(action(bgTools, 'Back'));
    expect(text, findsOneWidget);
    await tap(action(text, 'Font'));
    for (final family in [
      'Gulzar',
      'Lateef',
      'Noto Naskh Arabic',
      'اردو نستعلیق'
    ]) {
      final label = find.text(family);
      final choice = find.ancestor(
        of: label,
        matching: find.byType(ChoiceChip),
      );
      expect(choice, findsOneWidget);
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      await tap(choice);
      expect(
          tester.widget<AdvancedTextOverlay>(overlay).style.fontFamily,
          switch (family) {
            'Noto Naskh Arabic' => 'NotoNaskhArabic',
            'اردو نستعلیق' => 'NotoNastaliqUrdu',
            _ => family,
          });
    }
    await capture('text-13-offline-urdu-fonts');
    await tap(find.byTooltip('Close'));
    await tester.drag(overlay, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(
        tester.getRect(overlay).top, greaterThan(tester.getRect(poster).top));
    expectToolbarSlot(text);
    await capture('text-14-top-edge');

    await tester.drag(overlay, const Offset(0, 350));
    await tester.pumpAndSettle();
    final floor = tester.getRect(poster).bottom;
    expect(tester.getRect(overlay).bottom, lessThanOrEqualTo(floor + .01));
    expect(tester.getRect(overlay).center.dy, greaterThan(floor - 120));
    await capture('text-19-bottom-edge');

    // The same placement constraints must work horizontally, not only at the
    // top and bottom edges that were reported originally.
    final layer = find.byKey(const ValueKey('text-overlay-0'));
    final canvas = tester.getRect(layer);
    final scaled = find.descendant(
      of: layer,
      matching: find.byType(ScaledOverlay),
    );
    await tester.drag(overlay, Offset(-canvas.width * 2, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(scaled).left, closeTo(canvas.left, 1));
    await capture('text-20-left-edge');

    await tester.drag(overlay, Offset(canvas.width * 2, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(scaled).right, closeTo(canvas.right, 1));
    await capture('text-21-right-edge');

    final delete = action(text, 'Delete Text');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    expect(tester.getRect(tools).contains(tester.getCenter(delete)), isTrue);
    expectBackSlot(text);
    await capture('text-07-far-scroll');
    await tap(back);
    expect(text, findsNothing);
    expect(panel, findsNothing);
    expectToolbarSlot(main);
    await capture('text-08-back');
  });
}
