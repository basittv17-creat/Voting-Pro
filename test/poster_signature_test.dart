import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/widgets/poster_signature.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  testWidgets('All 18 strips keep the Urdu line and size', (tester) async {
    for (var i = 0; i < 18; i++) {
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
      final span = tester.widget<Text>(label).textSpan!;
      const line = 'یہ پوسٹر \u2066Voting Pro\u2069 سے بنایا گیا ہے';
      expect(span.toPlainText(), line);
      expect(tester.takeException(), isNull);
    }
  });
}
