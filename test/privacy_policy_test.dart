import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';

void main() {
  testWidgets('Settings opens the bundled privacy policy', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final policy = find.text('Privacy Policy');
    await tester.ensureVisible(policy);
    await tester.tap(policy);
    await tester.pumpAndSettle();
    final text = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(text.data, contains('Privacy Policy for Voting Pro'));
    expect(text.data, contains('Background removal'));
    expect(text.data, contains('Restart Project'));
    expect(text.data, contains('IndexedDB'));
    expect(text.data, contains('Data Storage and Deletion'));
    expect(text.data, contains('awasikharal@gmail.com'));
    expect(text.data,
        contains('Internet access and optional Android app updates'));
    expect(text.data, contains('Google Play In-App Updates'));
    expect(text.data, contains('device metadata'));
    expect(text.data, contains('updates are optional'));
    expect(text.data, contains('display cutouts'));
    expect(text.data, contains('used locally to keep controls accessible'));
    expect(text.data, contains('Automatic face centering'));
    expect(text.data, contains('Google ML Kit'));
    expect(text.data, contains('per-installation identifier'));
    expect(text.data, contains('device-local marker'));
    expect(text.data, isNot(contains('<p>')));
    expect(tester.takeException(), isNull);
  });
}
