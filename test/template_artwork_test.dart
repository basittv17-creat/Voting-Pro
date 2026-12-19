import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/template_artwork.dart';

void main() {
  const checksums = {
    'Metallic_VS_Battle_Template': 3511925408,
    'Neon_Purple_VS_Template': 3048681281,
    'Royal_A_vs_B_Battle_Template': 4077390255,
    'Royal_Battle_NameStrip_CleanOverlay': 2928123792,
    'Tagra_Muqabla_A_NamePlate': 599230320,
    'Tagra_Muqabla_B_NamePlate': 1054440264,
    'Tagra_Muqabla_Template': 97682517,
    'tagra_emerald_fire': 453342925,
    'tagra_royal_thunder': 389943548,
  };

  for (final entry in checksums.entries) {
    test('Dart renders the reference colors and alpha for ${entry.key}', () {
      final file = File('assets/templates/${entry.key}.lines');
      final art = paintTemplateLines(file.readAsBytesSync());
      var a = 1;
      var b = 0;
      for (final value in art.pixels) {
        a = (a + value) % 65521;
        b = (b + a) % 65521;
      }
      expect(b * 65536 + a, entry.value);
    });
  }
}
