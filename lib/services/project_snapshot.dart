import 'dart:convert';

/// Validate values before the editor applies a snapshot. Preserve overlay indices
/// even when an individual string is damaged, so styles stay on the right layer.
class ProjectSnapshot {
  ProjectSnapshot._(this.data, this.recovered);
  final Map<String, dynamic> data;
  final bool recovered;

  factory ProjectSnapshot.parse(
    String raw, {
    required Set<String> lettersA,
    required Set<String> lettersB,
    required Set<String> tagra,
    required Set<String> frames,
    required bool Function(String) validLabel,
  }) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>)
      throw const FormatException('Invalid project');
    final data = Map<String, dynamic>.of(decoded);
    var repaired = false;
    void check(String key, bool Function(Object) valid) {
      final value = data[key];
      if (value != null && !valid(value as Object)) {
        data.remove(key);
        repaired = true;
      }
    }

    bool finite(Object? v) => v is num && v.isFinite;
    for (final key in [
      'imageA',
      'imageB',
      'inlineOriginalA',
      'inlineOriginalB',
      'leftVotingSticker',
      'rightVotingSticker',
      'selectedReadyMadeTemplate',
      'aSideLabelText',
      'bSideLabelText',
      'vsStyle'
    ]) {
      check(key, (v) => v is String);
    }
    check('selectedStylishFrame', frames.contains);
    for (final key in ['selectedASideLabel', 'selectedBSideLabel']) {
      check(key, (v) => v is String && validLabel(v));
    }
    for (final key in [
      'templateANameEdited',
      'templateBNameEdited',
      'showVs'
    ]) {
      check(key, (v) => v is bool);
    }
    for (final key in ['frameColor', 'background']) {
      check(key, finite);
    }
    check('canvasRatio', (v) => v is num && v.isFinite && v >= .1 && v <= 10);
    check('frameWidth', (v) => v is num && v >= 0 && v <= 10);
    check('vsScale', (v) => v is num && v >= .5 && v <= 3);
    check('overlays', (v) => v is List);
    final overlays = data['overlays'];
    if (overlays is List && overlays.any((v) => v is! String)) {
      data['overlays'] = [for (final v in overlays) v is String ? v : ''];
      repaired = true;
    }
    for (final key in [...data.keys]) {
      if (key.endsWith('OverlayIds') ||
          key == 'textBgGradients' ||
          key == 'disabledTextBackgrounds') {
        check(key, (v) => v is List);
        final values = data[key];
        if (values is List) {
          final ids = values
              .whereType<int>()
              .where((v) => v >= 0 && overlays is List && v < overlays.length)
              .toList();
          if (ids.length != values.length) repaired = true;
          data[key] = ids;
        }
      }
    }
    for (final key in ['photoScales', 'templatePhotoScales']) {
      check(key, (v) => v is Map);
      final map = data[key];
      if (map is Map) {
        for (final side in ['a', 'b']) {
          final scale = map[side];
          if (scale != null &&
              (!finite(scale) ||
                  (scale as num) < (key == 'photoScales' ? 1 : .1) ||
                  scale > 8)) {
            map.remove(side);
            repaired = true;
          }
        }
      }
    }
    for (final key in ['tagraStickerOverlays', 'letterOverlays']) {
      check(key, (v) => v is List);
      final values = data[key];
      if (values is! List) continue;
      final accepted = <Map<String, dynamic>>[];
      for (final v in values) {
        if (v is! Map<String, dynamic>) {
          repaired = true;
          continue;
        }
        final catalog = key == 'tagraStickerOverlays'
            ? tagra
            : v['sideA'] == false
                ? lettersB
                : lettersA;
        if (!catalog.contains(v['asset'])) {
          repaired = true;
          continue;
        }
        if (v['sideA'] != null && v['sideA'] is! bool) {
          v.remove('sideA');
          repaired = true;
        }
        final scale = v['scale'];
        if (scale != null &&
            (!finite(scale) || (scale as num) < .2 || scale > 5)) {
          v.remove('scale');
          repaired = true;
        }
        accepted.add(v);
      }
      data[key] = accepted;
    }
    return ProjectSnapshot._(data, repaired);
  }
}
