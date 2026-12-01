import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/procedural_frame_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Ready-made gallery keeps decoded bytes within physical tile bounds',
      () async {
    final assets = [
      'assets/templates/Metallic_VS_Battle_Template.png',
      'assets/templates/Neon_Purple_VS_Template.png',
      'assets/templates/Royal_A_vs_B_Battle_Template.png',
      'assets/templates/Tagra_Muqabla_Template.png',
      'assets/templates/tagra_emerald_fire.png',
      'assets/templates/tagra_royal_thunder.png',
    ];
    Future<int> bytes(ImageProvider<Object> provider) async {
      final stream = provider.resolve(ImageConfiguration.empty);
      final result = Completer<int>();
      final listener = ImageStreamListener((info, _) {
        try {
          result.complete(info.sizeBytes);
        } finally {
          info.dispose();
        }
      }, onError: result.completeError);
      stream.addListener(listener);
      try {
        return await result.future;
      } finally {
        stream.removeListener(listener);
      }
    }

    var full = 0, tiles = 0;
    for (final asset in assets) {
      final thumbnail =
          FrameArtwork.thumbnailProvider(asset, const Size(120, 90), 2);
      full += await bytes(AssetImage(asset));
      final decoded = await bytes(thumbnail);
      expect(decoded, lessThanOrEqualTo(240 * 180 * 4));
      tiles += decoded;
    }
    debugPrint(
        'TEMPLATE_DECODE_BYTES original=$full bounded=$tiles tiles=${assets.length}');
    expect(tiles, lessThan(full));
  });
}
