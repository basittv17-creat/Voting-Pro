import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/text_background_plate.dart';

void main() {
  for (final (label, edges, radius) in const [
    ('plain square', EdgeInsets.zero, 0.0),
    ('rounded with adjusted edges', EdgeInsets.fromLTRB(9, 4, -7, 6), 8.0),
  ]) {
    testWidgets('$label: thicker border stays outside the text plate', (
      tester,
    ) async {
      const sampleKey = ValueKey('plate-sample');
      const plateKey = ValueKey('sample-text-plate');
      const fill = Color(0xFF6A420E);
      Future<void> render(double width) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: sampleKey,
                child: ColoredBox(
                  color: Colors.black,
                  child: SizedBox(
                    width: 240,
                    height: 140,
                    child: Center(
                      child: TextBackgroundPlate(
                        key: plateKey,
                        color: fill,
                        opacity: 1,
                        padding: 0,
                        radius: radius,
                        borderWidth: width,
                        edgeAdjustments: edges,
                        child: const SizedBox(
                          width: 100,
                          height: 50,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child:
                                Text('ووٹ', textDirection: TextDirection.rtl),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final sample = find.byKey(sampleKey);
      final plate = find.byKey(plateKey);
      final glyph = find.text('ووٹ');

      Future<int> samplePixel(int x, int y) async {
        final rgba = await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(sample);
          final image = await boundary.toImage(pixelRatio: 1);
          try {
            return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          } finally {
            image.dispose();
          }
        });
        final offset = (240 * y + x) * 4;
        return rgba!.getUint32(offset, Endian.big);
      }

      await render(0);
      final textBounds = tester.getRect(glyph);
      final plateBounds = tester.getRect(plate);
      final origin = tester.getTopLeft(sample);
      final edgeX = (plateBounds.left - origin.dx - edges.left).round();
      final edgeY = (plateBounds.center.dy - origin.dy).round();
      final inside = await samplePixel(edgeX + 3, edgeY);
      final outside = await samplePixel(edgeX - 3, edgeY);
      expect(inside, 0x6A420EFF);
      expect(outside, 0x000000FF);

      await render(6);
      expect(tester.getRect(glyph), textBounds);
      expect(tester.getRect(plate), plateBounds);
      expect(await samplePixel(edgeX + 3, edgeY), inside);
      expect(await samplePixel(edgeX - 3, edgeY), isNot(outside));
      expect(await samplePixel(edgeX - 8, edgeY), outside);
      expect(tester.takeException(), isNull);
    });
  }
}
