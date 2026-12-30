import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/widgets/poster_signature.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppLanguage.current = AppLanguage.defaultCode);

  test('Save rotation survives restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cycle = SignatureCycle()..restore(prefs);
    expect(PosterSignature.count, 18);
    for (var i = 0; i < 18; i++) {
      expect(cycle.index, i);
      await cycle.saved();
      final restored = SignatureCycle()..restore(prefs);
      expect(restored.index, (i + 1) % 18);
    }
    expect(cycle.index, 0);
  });

  const expectedLines = {
    'en': 'This poster was made with Voting Pro',
    'ur': 'یہ پوسٹر \u2066Voting Pro\u2069 سے بنایا گیا ہے',
    'hi': 'यह पोस्टर Voting Pro से बनाया गया है',
  };

  testWidgets('All 18 strips localize the line and keep their size',
      (tester) async {
    expect(expectedLines.keys, unorderedEquals(AppLanguage.languages.keys));
    for (final language in AppLanguage.languages.keys) {
      AppLanguage.current = language;
      for (var i = 0; i < PosterSignature.count; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(width: 320, child: PosterSignature(index: i)),
            ),
          ),
        );
        final strip = find.byType(PosterSignature);
        expect(tester.getSize(strip), const Size(320, 40));
        final label = find.descendant(of: strip, matching: find.byType(Text));
        final text = tester.widget<Text>(label);
        expect(text.textSpan!.toPlainText(), expectedLines[language]);
        expect(text.textDirection,
            language == 'ur' ? TextDirection.rtl : TextDirection.ltr);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('An existing signature reacts to language switches',
      (tester) async {
    AppLanguage.current = 'en';
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: SizedBox(width: 320, child: PosterSignature())),
      ),
    );
    final label = find.descendant(
      of: find.byType(PosterSignature),
      matching: find.byType(Text),
    );
    for (final language in ['en', 'ur', 'hi', 'en']) {
      AppLanguage.current = language;
      await tester.pump();
      expect(tester.widget<Text>(label).textSpan!.toPlainText(),
          expectedLines[language]);
      expect(tester.takeException(), isNull);
    }
  });
}
