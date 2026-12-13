import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/king_number_one_template.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

void main() {
  testWidgets('King Number One has empty editable photo and name slots',
      (tester) async {
    final picked = <bool>[];
    final edited = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 360,
            height: 390,
            child: KingNumberOneTemplate(
              onPickPhoto: picked.add,
              onEditName: edited.add,
            ),
          ),
        ),
      ),
    );
    final slots = tester.widgetList<TemplatePhotoViewport>(
      find.byType(TemplatePhotoViewport),
    );
    expect(slots, hasLength(2));
    expect(slots.every((slot) => slot.file == null), isTrue);
    expect(find.byType(Image), findsNothing);
    expect(find.text('E'), findsWidgets);
    expect(find.text('B'), findsWidgets);
    expect(find.text('P'), findsNothing);
    expect(find.text('A'), findsNothing);
    expect(find.text('M'), findsNothing);
    for (final side in ['A', 'B']) {
      await tester.tap(find.byKey(ValueKey('king-photo-$side')));
      await tester.tap(find.byKey(ValueKey('king-name-$side')));
    }
    expect(picked, [true, false]);
    expect(edited, [true, false]);
    expect(tester.takeException(), isNull);
  });

  test('King foreground renders ornament paths with clear portrait windows',
      () async {
    final recorder = ui.PictureRecorder();
    const KingNumberOnePainter().paint(
      Canvas(recorder),
      const Size(1200, 1300),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(1200, 1300);
    try {
      final rgba = (await image.toByteData())!.buffer.asUint8List();
      int alpha(int x, int y) => rgba[(y * 1200 + x) * 4 + 3];
      expect(alpha(300, 400), 0);
      expect(alpha(900, 400), 0);
      expect(alpha(300, 890), greaterThan(200));
      expect(alpha(900, 890), greaterThan(200));
      expect(alpha(600, 1100), greaterThan(200));
    } finally {
      image.dispose();
      picture.dispose();
    }
  });
}
