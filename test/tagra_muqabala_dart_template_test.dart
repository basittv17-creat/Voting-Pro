import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/tagra_muqabala_dart_template.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

void main() {
  testWidgets(
    'Tagra Muqabala Blue vs Fire is drawn in Dart and keeps A/B editing hooks',
    (tester) async {
      final picked = <bool>[];
      final edited = <bool>[];
      final selected = <bool>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 393,
              height: 294,
              child: TagraMuqabalaDartTemplate(
                nameA: '',
                nameB: '',
                onPickPhoto: picked.add,
                onEditName: edited.add,
                onPhotoSelected: selected.add,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TemplatePhotoViewport), findsNWidgets(2));
      expect(find.text('A SIDE NAME'), findsOneWidget);
      expect(find.text('B SIDE NAME'), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.byKey(const ValueKey('tagra-photo-A')));
      await tester.tap(find.byKey(const ValueKey('tagra-name-B')));

      expect(picked, [true]);
      expect(selected, [true]);
      expect(edited, [false]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tagra Muqabala Amethyst Inferno uses Dart art and retains photo/name editing',
    (tester) async {
      final picked = <bool>[];
      final edited = <bool>[];
      final selected = <bool>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 393,
              height: 294,
              child: TagraMuqabalaDartTemplate(
                style: TagraMuqabalaStyle.amethystInferno,
                nameA: '',
                nameB: '',
                onPickPhoto: picked.add,
                onEditName: edited.add,
                onPhotoSelected: selected.add,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TemplatePhotoViewport), findsNWidgets(2));
      expect(find.text('A SIDE NAME'), findsOneWidget);
      expect(find.text('B SIDE NAME'), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.byKey(const ValueKey('tagra-photo-B')));
      await tester.tap(find.byKey(const ValueKey('tagra-name-A')));

      expect(picked, [false]);
      expect(selected, [false]);
      expect(edited, [true]);
      expect(tester.takeException(), isNull);
    },
  );

}
