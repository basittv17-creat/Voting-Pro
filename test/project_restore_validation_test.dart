import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';

const _projectKey = 'voting_pro_project_v1';
const _backupKey = 'voting_pro_project_backup_v1';

void main() {
  testWidgets(
    'damaged fields do not discard valid saved poster content',
    (tester) async {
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
    },
  );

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
      final prefs = await SharedPreferences.getInstance();
      final restored =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      expect(restored['overlays'], ['Recovered poster']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
