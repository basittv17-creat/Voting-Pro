import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/services/tutorial_launch.dart';
import 'package:voting_pro/widgets/editor_guide.dart';

class _Install extends TutorialLaunchClient {
  _Install(this.fresh);

  bool fresh;
  int claims = 0;

  @override
  Future<bool> claimFreshInstall() async {
    claims++;
    final result = fresh;
    fresh = false;
    return result;
  }
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.current = 'en';
  });

  testWidgets('fresh install opens once and all lessons are read-only',
      (tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final install = _Install(true);
    Widget app() => MaterialApp(
          home: Editor(automaticGuide: true, tutorialClient: install),
        );
    await tester.pumpWidget(app());
    await _frames(tester);
    expect(install.claims, 1);
    expect(find.byType(EditorGuide), findsOneWidget);
    expect(find.text('Welcome to Voting Pro'), findsOneWidget);

    final next = find.byKey(const ValueKey('guide-next'));
    final highlight = find.byKey(const ValueKey('guide-highlight'));
    await tester.tap(next);
    await _frames(tester);
    expect(highlight, findsOneWidget);
    final title = find.byKey(const ValueKey('guide-title'));
    expect(tester.widget<Text>(title).data, 'Add Photo A');
    final card = find.byKey(const ValueKey('editor-guide-card'));
    expect(tester.getRect(card).overlaps(tester.getRect(highlight)), isFalse);
    // A spotlight tap advances the lesson, not the actual gallery picker.
    await tester.tap(highlight);
    await _frames(tester);
    expect(tester.widget<Text>(title).data, 'Add Photo B');
    await tester.tap(next);
    await _frames(tester);
    expect(find.text('Zoom and move a photo'), findsOneWidget);
    final dynamic editor = tester.state(find.byType(Editor));
    expect(editor.a, isNull);
    expect(editor.b, isNull);
    for (var step = 3; step < guideSteps.length; step++) {
      await tester.tap(next);
      await _frames(tester);
    }
    await tester.pumpAndSettle();
    expect(find.byType(EditorGuide), findsNothing);
    expect(editor.a, isNull);
    expect(editor.b, isNull);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(install.claims, 2);
    expect(find.byType(EditorGuide), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('updated user sees no automatic guide but can reopen it',
      (tester) async {
    final install = _Install(false);
    await tester.pumpWidget(MaterialApp(
      home: Editor(automaticGuide: true, tutorialClient: install),
    ));
    await tester.pumpAndSettle();
    expect(install.claims, 1);
    expect(find.byType(EditorGuide), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final help = find.byKey(const ValueKey('settings-guide'));
    await tester.ensureVisible(help);
    await tester.tap(help);
    await _frames(tester);
    expect(find.byType(EditorGuide), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('guide-skip')));
    await tester.pumpAndSettle();
    expect(find.byType(EditorGuide), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(help);
    await tester.tap(help);
    await _frames(tester);
    expect(find.byType(EditorGuide), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('guide-skip')));
    await tester.pumpAndSettle();
    expect(install.claims, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('skipping the first tour does not reopen it', (tester) async {
    final install = _Install(true);
    Widget app() => MaterialApp(
          home: Editor(automaticGuide: true, tutorialClient: install),
        );
    await tester.pumpWidget(app());
    await _frames(tester);
    await tester.tap(find.byKey(const ValueKey('guide-skip')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(EditorGuide), findsNothing);
    expect(install.claims, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('every lesson has Urdu and Hindi translations', () {
    addTearDown(() => AppLanguage.current = 'en');
    for (final language in ['ur', 'hi']) {
      AppLanguage.current = language;
      for (final step in guideSteps) {
        expect(AppLanguage.tr(step.title), isNot(step.title));
        expect(AppLanguage.tr(step.description), isNot(step.description));
      }
      expect(
        AppLanguage.tr('How to use Voting Pro'),
        isNot('How to use Voting Pro'),
      );
    }
  });
}
