import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/services/project_snapshot.dart';

ProjectSnapshot read(String raw) => ProjectSnapshot.parse(raw,
    lettersA: {'a'},
    lettersB: {'b'},
    frames: {},
    tagra: {'tagra'},
    validLabel: (_) => false);

void main() {
  test('repair preserves valid text, layers and the other side', () {
    final snapshot = read(jsonEncode({
      'overlays': ['Vote', 42, 'ووٹ'],
      'textOverlayIds': [0, 2, 100],
      'photoScales': {'a': -1, 'b': 2},
      'tagraStickerOverlays': [
        {'asset': 'removed'},
        {'asset': 'tagra', 'scale': 'bad'}
      ],
      'frameColor': 'damaged',
      'imageA': 'original.png',
    }));
    expect(snapshot.recovered, isTrue);
    expect(snapshot.data['overlays'], ['Vote', '', 'ووٹ']);
    expect(snapshot.data['textOverlayIds'], [0, 2]);
    expect(snapshot.data['photoScales'], {'b': 2});
    expect(snapshot.data['tagraStickerOverlays'], [
      {'asset': 'tagra'}
    ]);
    expect(snapshot.data['imageA'], 'original.png');
    expect(snapshot.data.containsKey('frameColor'), isFalse);
  });
  test('old valid snapshot needs no repair', () {
    expect(read('{"overlays":["old"]}').recovered, isFalse);
  });
  test('malformed JSON and invalid roots are reported', () {
    for (final raw in ['oops', '[]']) {
      expect(() => read(raw), throwsFormatException);
    }
  });
}
