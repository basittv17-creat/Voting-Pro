import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/tagra_sticker_artwork.dart';

void main() {
  testWidgets('all 12 stickers paint and pass taps through the empty margins', (
    tester,
  ) async {
    final ids = TagraStickerArtwork.ids;
    expect(ids, hasLength(12));
    for (final id in ids) {
      final taps = <String>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 180,
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps.add('background'),
                  ),
                  GestureDetector(
                    onTap: () => taps.add('sticker'),
                    child: TagraStickerArtwork(id),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final artwork = find.byType(TagraStickerArtwork);
      await tester.tapAt(tester.getTopLeft(artwork) + const Offset(1, 1));
      await tester.tapAt(tester.getCenter(artwork));
      expect(taps, ['background', 'sticker'], reason: id);
      expect(tester.takeException(), isNull, reason: id);
    }
  });

  testWidgets('painted details near a sticker edge receive taps',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 260,
            height: 241,
            child: GestureDetector(
              onTap: () => taps++,
              child: TagraStickerArtwork(TagraStickerArtwork.ids[2]),
            ),
          ),
        ),
      ),
    );

    final origin = tester.getTopLeft(find.byType(TagraStickerArtwork));
    // A painted detail on the left edge of Green Crown.
    await tester.tapAt(origin + const Offset(16.5, 123.5));
    expect(taps, 1);
  });
}
