import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:voting_pro/widgets/dart_versus_battle_template.dart';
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

  testWidgets('Procedural template previews preserve the original photo colors',
      (tester) async {
    final directory =
        Directory.systemTemp.createTempSync('voting-photo-colors-');
    addTearDown(() => directory.deleteSync(recursive: true));
    const rgb = (28, 158, 221);
    final original = img.Image(width: 80, height: 120)
      ..clear(img.ColorRgb8(rgb.$1, rgb.$2, rgb.$3));
    final photo = File('${directory.path}/photo.png')
      ..writeAsBytesSync(img.encodePng(original));

    const boundaryKey = ValueKey('color-test-poster');
    Future<void> mount(Widget child) => tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: SizedBox(width: 393, height: 295, child: child),
              ),
            ),
          ),
        );
    await mount(const SizedBox.expand());
    await tester.runAsync(() async {
      await precacheImage(
        FileImage(photo),
        tester.element(find.byKey(boundaryKey)),
      ).timeout(const Duration(seconds: 6));
    });
    expect(tester.takeException(), isNull);

    for (final template in [
      DartVersusBattleTemplate(
        photoA: photo,
        photoB: photo,
        nameA: '',
        nameB: '',
        onPickPhoto: (_) {},
        onEditName: (_) {},
      ),
      for (final style in TagraMuqabalaStyle.values)
        TagraMuqabalaDartTemplate(
          style: style,
          photoA: photo,
          photoB: photo,
          nameA: '',
          nameB: '',
          onPickPhoto: (_) {},
          onEditName: (_) {},
        ),
    ]) {
      await mount(template);
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      final origin = boundary.localToGlobal(Offset.zero);
      final photoCenters = [
        for (final image in find.byType(Image).evaluate())
          (image.renderObject! as RenderBox).localToGlobal(
                (image.renderObject! as RenderBox).size.center(Offset.zero),
              ) -
              origin,
      ];
      expect(photoCenters, hasLength(2));
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          for (final point in photoCenters) {
            final index =
                (point.dy.round() * image.width + point.dx.round()) * 4;
            expect(pixels.getUint8(index), closeTo(rgb.$1, 1));
            expect(pixels.getUint8(index + 1), closeTo(rgb.$2, 1));
            expect(pixels.getUint8(index + 2), closeTo(rgb.$3, 1));
          }
        } finally {
          image.dispose();
        }
      });
      expect(tester.takeException(), isNull);
    }
  });
}
