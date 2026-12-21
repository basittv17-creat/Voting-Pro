import 'dart:io';
import 'duel_painter.dart';
import 'template_artwork.dart';
import 'template_photo_viewport.dart';

import 'package:flutter/material.dart';
import '../app_language.dart';

enum TagraArena {
  thunder('tagra_royal_thunder', 'رائل تھنڈر'),
  emerald('tagra_emerald_fire', 'ایمرلڈ فائر'),
  palace('tagra_palace', 'شیش محل', DuelArt.palace),
  turbo('tagra_turbo', 'ٹربو ریس', DuelArt.turbo),
  lunar('tagra_lunar', 'چاند نگر', DuelArt.lunar);

  const TagraArena(this.id, this.urdu, [this.art]);
  final DuelArt? art;
  final String id;
  final String urdu;
  String get asset => 'assets/templates/$id.lines';

  static TagraArena? fromId(String? id) {
    for (final arena in values) {
      if (arena.id == id) return arena;
    }
    return null;
  }
}

/// Geometry is in artwork pixels so a saved crop survives viewport changes.
class TagraArenaPoster extends StatelessWidget {
  const TagraArenaPoster({
    super.key,
    required this.arena,
    required this.urdu,
    this.photoA,
    this.photoB,
    this.nameA = '',
    this.nameB = '',
    this.scales = const {},
    this.offsets = const {},
    this.onPick,
    this.onSelect,
    this.selectedSideA,
    this.onName,
    this.onTransform,
    this.photoBackgroundBuilder,
    this.photoImageBuilder,
    this.exporting = false,
    this.artworkCacheWidth,
  });

  final TagraArena arena;
  final bool urdu, exporting;
  final int? artworkCacheWidth;
  final File? photoA, photoB;
  final String nameA, nameB;
  final Map<bool, double> scales;
  final Map<bool, Offset> offsets;
  final ValueChanged<bool>? onPick, onSelect, onName;
  final bool? selectedSideA;
  final void Function(bool, double, Offset)? onTransform;
  final PhotoViewportImageBuilder? Function(bool)? photoImageBuilder;
  final Widget Function(bool sideA)? photoBackgroundBuilder;

  @override
  Widget build(BuildContext context) {
    final round = arena == TagraArena.emerald;
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 1200,
        height: 900,
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xff172735))),
            for (final side in [true, false])
              Positioned(
                left: (side ? 300.0 : 900.0) - (round ? 218 : 220),
                top: round ? 251 : 258,
                width: round ? 436 : 440,
                height: round ? 436 : 420,
                child: TemplatePhotoViewport(
                  faceCenteringSide: side,
                  key: ValueKey('arena-photo-${side ? "A" : "B"}'),
                  file: side ? photoA : photoB,
                  imageBuilder: photoImageBuilder?.call(side),
                  background: photoBackgroundBuilder?.call(side),
                  scale: scales[side] ?? 1,
                  offset: offsets[side] ?? Offset.zero,
                  photoInsets: round
                      ? const EdgeInsets.fromLTRB(68, 65, 66, 66)
                      : const EdgeInsets.fromLTRB(32, 23, 31, 23),
                  minScale: 0.5,
                  maxScale: 7,
                  semanticLabel: urdu
                      ? (side ? 'تصویر اے' : 'تصویر بی')
                      : AppLanguage.tr('Photo ${side ? "A" : "B"}'),
                  interactive: !exporting,
                  selected: selectedSideA == side,
                  onPick: onPick == null ? null : () => onPick!(side),
                  onSelected: onSelect == null ? null : () => onSelect!(side),
                  onTransform: exporting || onTransform == null
                      ? null
                      : (scale, offset) => onTransform!(side, scale, offset),
                  placeholder: exporting || onPick == null
                      ? const SizedBox.expand()
                      : const Center(
                          child: Icon(Icons.add_photo_alternate_outlined,
                              color: Colors.white70, size: 68),
                        ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: arena.art == null
                    ? TemplateArtwork(
                        arena.asset,
                        fit: BoxFit.fill,
                        cacheWidth: artworkCacheWidth,
                      )
                    : CustomPaint(painter: DuelPainter(arena.art!)),
              ),
            ),
            for (final side in [true, false])
              Positioned(
                left: side ? 90 : 690,
                top: 713,
                width: 420,
                height: 110,
                child: GestureDetector(
                  key: ValueKey('arena-name-${side ? "A" : "B"}'),
                  behavior: HitTestBehavior.opaque,
                  onTap:
                      exporting || onName == null ? null : () => onName!(side),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          (side ? nameA : nameB).trim().isNotEmpty
                              ? (side ? nameA : nameB)
                              : (exporting || onName == null
                                  ? ''
                                  : (urdu ? 'نام لکھیں' : AppLanguage.tr('Add name'))),
                          textDirection: RegExp(r'[\u0600-\u06FF]')
                                      .hasMatch(side ? nameA : nameB) ||
                                  (urdu && (side ? nameA : nameB).isEmpty)
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          semanticsLabel: exporting || onName == null
                              ? null
                              : AppLanguage.tr(side
                                  ? 'Edit name for side A'
                                  : 'Edit name for side B'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'NotoNastaliqUrdu',
                            fontFamilyFallback: ['RobotoLocal'],
                            fontSize: 48,
                            color: Color(0xffffedbc),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

