import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/services/mask_history.dart';

void main() {
  test('Current alpha survives reopening alongside Undo and Redo', () async {
    final root = await Directory.systemTemp.createTemp();
    addTearDown(() => root.delete(recursive: true));
    final cutout = File('${root.path}/cutout.png');
    final current = Uint8List.fromList([19, 65, 177, 255]);
    final previous = Uint8List.fromList([255, 255, 255, 255]);
    final next = Uint8List.fromList([0, 0, 0, 0]);
    await MaskHistory.save(cutout, 2, 2, [previous], [next], current: current);
    final loaded = await MaskHistory.load(cutout, 2, 2);
    expect(loaded.current, current);
    expect(loaded.undo.single, previous);
    expect(loaded.redo.single, next);
  });

  test(
    'Cutout histories are independent, bounded and safe after truncation',
    () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      final a = File('${directory.path}/a.png'),
          b = File('${directory.path}/b.png');
      final mask = Uint8List.fromList([0, 64, 128, 255]);
      await MaskHistory.save(a, 2, 2, [mask], []);
      await MaskHistory.save(b, 2, 2, [], [mask]);
      expect((await MaskHistory.read(a, 2, 2)).$1.single, mask);
      expect((await MaskHistory.read(b, 2, 2)).$2.single, mask);
      expect((await MaskHistory.read(a, 1, 4)).$1, isEmpty);
      await MaskHistory.sidecar(b).writeAsBytes([1, 2]);
      expect((await MaskHistory.read(b, 2, 2)).$2, isEmpty);
      expect(
        MaskHistory.limit(1600 * 1600) * 1600 * 1600,
        lessThanOrEqualTo(MaskHistory.maxBytes),
      );
    },
  );
}
