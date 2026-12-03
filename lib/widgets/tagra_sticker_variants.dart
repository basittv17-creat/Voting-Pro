part of 'tagra_sticker_artwork.dart';

// Each crest surrounds the original vector calligraphy with new artwork.
const _variants = <String, _StickerVariant>{
  'vector:tagra/Tagra_Muqabla_13_Amethyst_Crest': _StickerVariant(
    artwork: sticker01,
    hueStart: 345,
    hueSpan: 38,
    hueShift: -68,
    frame: [
      (
        0xff1b0d32,
        'M150,2 L282,63 L297,137 L272,217 L150,278 L28,217 L3,137 L18,63 Z'
      ),
      (
        0xffbd83f8,
        'M150,8 L277,67 L290,137 L267,213 L150,270 L33,213 L10,137 L23,67 Z'
      ),
      (
        0xff492366,
        'M150,18 L268,73 L280,137 L259,204 L150,259 L41,204 L20,137 L32,73 Z'
      ),
      (
        0xffecd4ff,
        'M24,110 L33,122 L27,143 L17,128 Z M276,110 L283,128 L273,143 L267,122 Z'
      ),
      (0xfff4ce71, 'M150,242 L166,256 L150,270 L134,256 Z'),
    ],
  ),
  'vector:tagra/Tagra_Muqabla_14_Sapphire_Shield': _StickerVariant(
    artwork: sticker02,
    hueStart: 345,
    hueSpan: 52,
    hueShift: 205,
    frame: [
      (
        0xff071a39,
        'M150,5 L288,53 L286,146 L261,206 L213,244 L150,277 L87,244 L39,206 L14,146 L12,53 Z'
      ),
      (
        0xff91e8ff,
        'M150,12 L281,59 L279,146 L255,202 L209,239 L150,269 L91,239 L45,202 L21,146 L19,59 Z'
      ),
      (
        0xff123769,
        'M150,22 L271,66 L269,144 L247,196 L203,230 L150,258 L97,230 L53,196 L31,144 L29,66 Z'
      ),
      (
        0xff4c96e2,
        'M29,74 L47,65 L65,197 L45,180 Z M271,74 L255,180 L235,197 L253,65 Z'
      ),
      (0xffd6fbff, 'M150,242 L169,250 L150,260 L131,250 Z'),
    ],
  ),
  'vector:tagra/Tagra_Muqabla_15_Ruby_Comet': _StickerVariant(
    artwork: sticker10,
    hueStart: 155,
    hueSpan: 113,
    hueShift: 155,
    frame: [
      (
        0xff360819,
        'M4,231 L37,188 L12,180 L65,140 L21,128 L84,92 L57,82 L168,42 L194,14 L217,31 L272,9 L258,46 L297,54 L255,88 L291,97 L247,137 L287,146 L226,188 L261,206 L179,238 L103,267 L127,235 L30,264 L58,230 Z'
      ),
      (
        0xffeb485a,
        'M13,227 L77,179 L28,178 L91,135 L36,124 L121,86 L81,81 L189,43 L202,25 L217,39 L260,22 L249,53 L281,59 L229,101 L276,102 L226,144 L268,150 L189,191 L243,205 L125,248 L149,220 L45,252 L74,218 Z'
      ),
      (
        0xfff9ad83,
        'M21,223 L69,190 L83,192 L42,223 Z M233,51 L259,32 L252,49 L226,67 Z M198,219 L245,204 L217,223 L183,234 Z'
      ),
      (
        0xffffd7b7,
        'M266,26 L274,12 L277,25 L290,28 L277,32 L275,45 L271,33 L260,31 Z'
      ),
    ],
  ),
  'vector:tagra/Tagra_Muqabla_16_Jade_Medal': _StickerVariant(
    artwork: sticker07,
    hueStart: 8,
    hueSpan: 72,
    hueShift: 108,
    frame: [
      (
        0xff10332d,
        'M150,2 L198,10 L240,32 L273,65 L292,102 L298,140 L292,178 L273,215 L240,248 L198,270 L150,278 L102,270 L60,248 L27,215 L8,178 L2,140 L8,102 L27,65 L60,32 L102,10 Z'
      ),
      (
        0xffddbb70,
        'M150,8 L196,16 L236,37 L268,69 L285,104 L291,140 L285,176 L268,211 L236,243 L196,264 L150,272 L104,264 L64,243 L32,211 L15,176 L9,140 L15,104 L32,69 L64,37 L104,16 Z'
      ),
      (
        0xff17604b,
        'M150,18 L193,26 L230,45 L260,75 L276,108 L282,140 L276,172 L260,205 L230,235 L193,254 L150,262 L107,254 L70,235 L40,205 L24,172 L18,140 L24,108 L40,75 L70,45 L107,26 Z'
      ),
      (
        0xffffe6aa,
        'M18,123 L27,139 L18,155 L9,139 Z M282,123 L291,139 L282,155 L273,139 Z M150,255 L164,265 L150,275 L136,265 Z'
      ),
    ],
  ),
};

class _StickerVariant {
  const _StickerVariant({
    required this.artwork,
    required this.hueStart,
    required this.hueSpan,
    required this.hueShift,
    required this.frame,
  });

  static const viewport = Size(300, 280);

  final _StickerPaths artwork;
  final double hueStart;
  final double hueSpan;
  final double hueShift;
  final List<(int, String)> frame;

  Color recolor(Color original) {
    final hsl = HSLColor.fromColor(original);
    final hueFromStart = (hsl.hue - hueStart) % 360;
    if (hueFromStart > hueSpan || hsl.saturation < 0.25) return original;
    return hsl.withHue((hsl.hue + hueShift) % 360).toColor();
  }
}
