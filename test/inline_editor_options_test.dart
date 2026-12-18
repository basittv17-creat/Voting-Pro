import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/editor_options_panel.dart';
import 'package:voting_pro/widgets/procedural_frame_preview.dart';

final _toolbar = find.byKey(const PageStorageKey('main-toolbar'));
final _panel = find.byType(EditorOptionsPanel);

Future<void> _tapTool(WidgetTester tester, String title) async {
  final action = find.descendant(
    of: _toolbar,
    matching: find.text(AppLanguage.tr(title)),
  );
  await tester.ensureVisible(action);
  await tester.tap(action);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    AppLanguage.current = 'en';
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Main tool options share one panel at 320 dp', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final toolbarBounds = tester.getRect(_toolbar);
    final posterBounds = tester.getRect(find.byType(Screenshot));

    for (final (tool, title) in const [
      ('VS Styles', 'VS Styles'),
      ('A Style', 'A Style'),
      ('B Style', 'B Style'),
      ('A Side Label', 'A Side Label'),
      ('B Side Label', 'B Side Label'),
      ('3D Backgrounds', 'Background'),
      ('Stickers', 'Stickers'),
      ('Frame', 'Frame'),
      ('Emoji', 'Emoji'),
      ('Canvas', 'Canvas'),
      ('Voting Sticker', 'Voting Sticker'),
      ('Stylish Frames', 'Stylish Frames'),
      ('تگڑا مقابلہ اسٹیکرز', 'تگڑا مقابلہ اسٹیکرز'),
      ('Ready-made Templates', 'Ready-made Templates'),
    ]) {
      await _tapTool(tester, tool);
      expect(_panel, findsOneWidget);
      expect(
        find.descendant(of: _panel, matching: find.text(AppLanguage.tr(title))),
        findsOneWidget,
      );
      expect(tester.getRect(_toolbar), toolbarBounds);
      expect(tester.getRect(find.byType(Screenshot)), posterBounds);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.getBottomLeft(_panel).dy, lessThan(toolbarBounds.top));
      expect(tester.takeException(), isNull);
    }

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(tester.getRect(_toolbar), toolbarBounds);
  });

  testWidgets(
      'Template grid exposes seventeen choices and selects Royal Battle', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    await _tapTool(tester, 'Ready-made Templates');
    final grid = tester.widget<GridView>(
      find.descendant(of: _panel, matching: find.byType(GridView)),
    );
    expect(grid.childrenDelegate.estimatedChildCount, 17);
    await tester.tap(find.text('Royal Battle'));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(find.text('Classic Editor'), findsOneWidget);
    expect(find.byType(Screenshot), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Repeated template switches use shared vector frame rendering',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': '{"showVs":false}',
    });
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(786, 1640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final editor = tester.state(find.byType(Editor)) as dynamic;
    final poster = find.byType(Screenshot);
    final choices =
        find.descendant(of: _panel, matching: find.byType(GridView));
    const frame = 'assets/stylish_frames/01_royal_gold_frame.png';

    final originalSave = editor.projectSaveFuture;
    editor.readyMadeTemplatesTool();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    editor.readyMadeTemplatesTool();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(editor.projectSaveFuture, same(originalSave));

    Future<Finder> openChoice(String label) async {
      editor.readyMadeTemplatesTool();
      await tester.pumpAndSettle();
      final item = find.ancestor(
        of: find.descendant(of: choices, matching: find.text(label)),
        matching: find.byType(InkWell),
      );
      await tester.scrollUntilVisible(
        item,
        90,
        scrollable: find.descendant(
          of: choices,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      return item;
    }

    for (var round = 0; round < 3; round++) {
      final royal = await openChoice('Royal Blue');
      final thumbnail = find.descendant(
        of: royal,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter is ProceduralFramePainter &&
              (widget.painter! as ProceduralFramePainter).frame.asset == frame,
        ),
      );
      expect(thumbnail, findsOneWidget);
      final tile = tester.getSize(thumbnail);
      expect(tile.width, lessThanOrEqualTo(136));
      expect(tile.height, lessThanOrEqualTo(116));
      expect(
        find.descendant(of: royal, matching: find.byType(Image)),
        findsNothing,
      );

      await tester.tapAt(tester.getCenter(royal));
      await tester.pumpAndSettle();
      final artwork = find.descendant(
        of: poster,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter is ProceduralFramePainter &&
              (widget.painter! as ProceduralFramePainter).frame.asset == frame,
        ),
      );
      expect(artwork, findsOneWidget);

      final emerald = await openChoice('Royal Emerald — Dart Drawn');
      await tester.tapAt(tester.getCenter(emerald));
      await tester.pumpAndSettle();
      expect(editor.selectedReadyMadeTemplate, 'dart_royal_emerald_battle');
      expect(_panel, findsNothing);
      expect(tester.takeException(), isNull);
    }

    await tester.pump(const Duration(milliseconds: 700));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('voting_pro_project_v1'),
        contains('dart_royal_emerald_battle'));
  });

  testWidgets('New Tagra stickers and A/B styles have separate tap targets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    final dynamic state = tester.state(find.byType(Editor));
    await tester.runAsync(() async {
      await state.projectRestoreFuture;
    });
    await tester.pumpAndSettle();

    final gallery = find.descendant(
      of: _panel,
      matching: find.byType(Scrollable),
    );
    Finder option(String title) =>
        find.descendant(of: _panel, matching: find.text(title));

    Finder tile(String title) => find.ancestor(
          of: option(title),
          matching: find.byType(OutlinedButton),
        );

    await _tapTool(tester, 'تگڑا مقابلہ اسٹیکرز');
    final grid = tester.widget<GridView>(
      find.descendant(of: _panel, matching: find.byType(GridView)),
    );
    expect(grid.childrenDelegate.estimatedChildCount, 16);
    final jade = tile('16 Jade Medal');
    await tester.scrollUntilVisible(jade, 72, scrollable: gallery);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(jade));
    await tester.pumpAndSettle();
    const jadeId = 'vector:tagra/Tagra_Muqabla_16_Jade_Medal';
    expect(state.selectedTagraStickerIndex, 0);
    expect(state.selectedLetterOverlayIndex, isNull);
    expect(state.tagraStickerOverlays.single.asset, jadeId);

    for (final (index, title) in const [(0, 'A Style'), (1, 'B Style')]) {
      await _tapTool(tester, title);
      final other = state.letterOverlays[1 - index].asset;
      expect(option(title), findsOneWidget);
      expect(state.selectedLetterOverlayIndex, index);
      expect(state.selectedTagraStickerIndex, isNull);

      final secondStyle = tile('$title 02');
      await tester.scrollUntilVisible(secondStyle, 72, scrollable: gallery);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(secondStyle));
      await tester.pumpAndSettle();
      expect(
        state.letterOverlays[index].asset,
        endsWith('${title.replaceAll(' ', '_')}_02.png'),
      );
      expect(state.letterOverlays[1 - index].asset, other);
      expect(state.selectedLetterOverlayIndex, index);
      expect(state.selectedTagraStickerIndex, isNull);
      expect(state.tagraStickerOverlays.single.asset, jadeId);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Canvas choices and emoji update the poster immediately', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    await _tapTool(tester, 'Canvas');
    final banner = find.text('Banner 2:1');
    await tester.ensureVisible(banner);
    await tester.tap(banner);
    await tester.pumpAndSettle();
    final poster = find.byType(Screenshot);
    final artwork = find.byKey(const ValueKey('poster-artwork'));
    final size = tester.getSize(artwork);
    expect(size.width / size.height, closeTo(2, 0.001));
    final capture = tester.getSize(poster);
    expect(capture.width, closeTo(size.width, 0.01));
    expect(capture.height - size.height, closeTo(size.width / 8, 0.01));
    await _tapTool(tester, 'Emoji');
    await tester.tap(find.byTooltip('⭐'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: poster, matching: find.text('⭐')), findsOneWidget);
    expect(_panel, findsOneWidget);
  });

  testWidgets('Language menu saves the chosen language', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(() => AppLanguage.current = 'en');
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(find.text('Save Poster ↓'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(find.text('पोस्टर सहेजें ↓'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppLanguage.preferenceKey), 'hi');
    await tester.tap(find.byTooltip('सेटिंग्स'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(find.text('پوسٹر محفوظ کریں ↓'), findsOneWidget);
    expect(prefs.getString(AppLanguage.preferenceKey), 'ur');
    await tester.tap(find.byTooltip('ترتیبات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Save Poster ↓'), findsOneWidget);
    expect(prefs.getString(AppLanguage.preferenceKey), 'en');
  });
}
