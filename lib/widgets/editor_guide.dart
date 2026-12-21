import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_language.dart';

const _gold = Color(0xffffd84d);

class GuideStep {
  const GuideStep(this.title, this.description, this.icon, {
    this.targets = const [],
    this.pinch = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final List<String> targets;
  final bool pinch;
}

const guideSteps = <GuideStep>[
  GuideStep(
    "Welcome to Voting Pro",
    "Learn the editor with this short guided tour. Nothing in your own poster is changed while you practise. You can skip at any time.",
    Icons.school_outlined,
    targets: [],
  ),
  GuideStep(
    "Add Photo A",
    "Tap Add Photo A (or the left photo slot), then choose a picture from your gallery. The app tries to centre a face once without blocking editing.",
    Icons.add_a_photo_outlined,
    targets: ["guide-tool-Add Photo A","guide-tool-Change Photo A","photo-frame-A","editor-photo-viewport-A"],
  ),
  GuideStep(
    "Add Photo B",
    "Use Add Photo B for the second person. Each photo has its own crop and position.",
    Icons.person_add_alt_1,
    targets: ["guide-tool-Add Photo B","guide-tool-Change Photo B","photo-frame-B","editor-photo-viewport-B"],
  ),
  GuideStep(
    "Zoom and move a photo",
    "Touch a photo with two fingers. Spread your fingers to zoom in; bring them together to zoom out. Drag with one finger to move it in any direction. Automatic centring never locks it.",
    Icons.zoom_in,
    targets: ["photo-frame-A","editor-photo-viewport-A","guide-tool-Add Photo A"],
    pinch: true,
  ),
  GuideStep(
    "Photo controls",
    "Tap an existing photo to open its tools. In the Classic Editor, use Replace Photo, Zoom In, Zoom Out and Fit Photo; scroll the photo tools for more options.",
    Icons.tune,
    targets: ["guide-photo-Zoom In","photo-frame-A","editor-photo-viewport-A"],
  ),
  GuideStep(
    "Photo backgrounds",
    "After selecting a photo, scroll its tools to Backgrounds and choose a scene or colour. In ready-made templates use A BG or B BG for the individual photo.",
    Icons.wallpaper_outlined,
    targets: ["guide-photo-Backgrounds","photo-frame-A","editor-photo-viewport-A"],
  ),
  GuideStep(
    "Remove the background",
    "Tap BG Remover, select A or B and remove the background. Use the brush and restore tools to refine the cutout, then apply your changes.",
    Icons.content_cut,
    targets: ["guide-tool-BG Remover","guide-photo-Remove Background"],
  ),
  GuideStep(
    "Ready-made templates",
    "Tap Ready-made Templates or Templates. Browse the designs and select one to apply it. Use Change Photo A/B and Fit Photo A/B as needed. Classic Editor returns to the normal layout.",
    Icons.dashboard_customize_outlined,
    targets: ["guide-tool-Ready-made Templates","guide-tool-Templates"],
  ),
  GuideStep(
    "Names and labels",
    "Tap the A or B name strip on the poster to edit a name. A Side Label and B Side Label let you select individual label designs.",
    Icons.badge_outlined,
    targets: ["guide-tool-A Side Label","guide-tool-B Side Label","photo-name-strip-A"],
  ),
  GuideStep(
    "Add and style text",
    "Tap Text, then Add Text. Select text on the poster to edit it, change its font, size, colour, effects, background or layer. Drag or pinch to position and resize it.",
    Icons.text_fields,
    targets: ["guide-tool-Text","guide-photo-Add Text"],
  ),
  GuideStep(
    "Stickers and emoji",
    "Open Stickers, Voting Sticker, Emoji or Tagra stickers. Choose a design, then tap, drag or pinch the item on the poster to adjust it.",
    Icons.emoji_emotions_outlined,
    targets: ["guide-tool-Stickers","guide-tool-Voting Sticker","guide-tool-Emoji"],
  ),
  GuideStep(
    "Poster background and frame",
    "Use 3D Backgrounds or Background to change the whole poster background. Frame and Stylish Frames change the border; VS Styles changes the VS emblem.",
    Icons.border_outer,
    targets: ["guide-tool-3D Backgrounds","guide-tool-Background","guide-tool-Frame","guide-tool-Stylish Frames"],
  ),
  GuideStep(
    "Canvas size",
    "Tap Canvas to choose a poster aspect ratio. Check the preview before saving, so the design fits where you want to share it.",
    Icons.aspect_ratio,
    targets: ["guide-tool-Canvas"],
  ),
  GuideStep(
    "Save your poster",
    "Tap Save Poster to export the finished image to your device. Your editing project is also saved locally as you work.",
    Icons.download_rounded,
    targets: ["guide-save"],
  ),
  GuideStep(
    "Share your poster",
    "Tap the Share icon beside Save Poster to share the exported image in another app.",
    Icons.share_outlined,
    targets: ["guide-share"],
  ),
  GuideStep(
    "Settings and help",
    "Open the three-dot menu to change language, share the app, check for Android updates, read the privacy policy or open How to use Voting Pro again.",
    Icons.more_vert_rounded,
    targets: ["guide-settings"],
  ),
  GuideStep(
    "You are ready!",
    "Start editing your poster. The bottom toolbar scrolls sideways to reveal more tools. If you want to start over, Restart Project clears the current project only after confirmation.",
    Icons.check_circle_outline,
    targets: [],
  ),
];

/// A read-only coach overlay. The highlighted region advances the tour rather
/// than forwarding pointer events into the actual editor or opening a picker.
class EditorGuide extends StatefulWidget {
  const EditorGuide({super.key, required this.findTarget});

  final BuildContext? Function(List<String> targets) findTarget;

  @override
  State<EditorGuide> createState() => _EditorGuideState();
}

class _EditorGuideState extends State<EditorGuide>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _surface = GlobalKey();
  final _scrollPositions = <ScrollableState, double>{};
  late final AnimationController _motion;
  int _index = 0;
  int _measurement = 0;
  Rect? _target;
  bool _gestureChanged = false;
  bool _closing = false;

  GuideStep get _step => guideSteps[_index];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _measure();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
      _motion.value = .5;
    } else if (!_motion.isAnimating) {
      _motion.repeat(reverse: true);
    }
    _measure();
  }

  @override
  void didChangeMetrics() => _measure();

  void _measure() {
    final serial = ++_measurement;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closing || serial != _measurement) return;
      final target = widget.findTarget(_step.targets);
      if (target == null || !target.mounted) {
        if (_target != null) setState(() => _target = null);
        return;
      }
      // Remember positions before revealing offscreen controls. No project
      // fields or editor selections are changed by this guide.
      target.visitAncestorElements((element) {
        if (element is StatefulElement && element.state is ScrollableState) {
          final scroll = element.state as ScrollableState;
          if (scroll.position.hasPixels) {
            _scrollPositions.putIfAbsent(scroll, () => scroll.position.pixels);
          }
        }
        return true;
      });
      Scrollable.ensureVisible(target, alignment: .5, duration: Duration.zero);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _closing || serial != _measurement || !target.mounted) {
          return;
        }
        final box = target.findRenderObject();
        final surface = _surface.currentContext?.findRenderObject();
        Rect? rect;
        if (box is RenderBox && box.hasSize &&
            surface is RenderBox && surface.hasSize) {
          final first = surface.globalToLocal(box.localToGlobal(Offset.zero));
          final last = surface.globalToLocal(
            box.localToGlobal(box.size.bottomRight(Offset.zero)),
          );
          final bounds = Offset.zero & surface.size;
          final visible = Rect.fromPoints(first, last).inflate(5).intersect(bounds);
          if (visible.isFinite && visible.width > 14 && visible.height > 14) {
            // On very large/tall photo apertures highlight the gesture area
            // instead of dimming every available space for the lesson card.
            rect = Rect.fromCenter(
              center: visible.center,
              width: math.min(visible.width, bounds.width * .88),
              height: math.min(visible.height, bounds.height * .42),
            ).intersect(bounds);
          }
        }
        if (_target != rect) setState(() => _target = rect);
      });
      // A zero-duration scroll may not otherwise request a frame.
      WidgetsBinding.instance.ensureVisualUpdate();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  void _go(int index) {
    if (_closing) return;
    if (index >= guideSteps.length) {
      _close();
      return;
    }
    if (index < 0) return;
    setState(() {
      _index = index;
      _target = null;
      _gestureChanged = false;
    });
    _measure();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    final positions = Map<ScrollableState, double>.of(_scrollPositions);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in positions.entries) {
        if (!entry.key.mounted) continue;
        final scroll = entry.key.position;
        if (!scroll.hasPixels || !scroll.hasContentDimensions) continue;
        final restored = entry.value
            .clamp(scroll.minScrollExtent, scroll.maxScrollExtent)
            .toDouble();
        if (scroll.pixels != restored) scroll.jumpTo(restored);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
    super.dispose();
  }

  Widget _hand({required bool pinch}) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _motion,
      builder: (context, _) {
        final phase = Curves.easeInOut.transform(_motion.value);
        if (pinch) {
          final spread = 10 + phase * 38;
          return SizedBox(
            width: 130,
            height: 78,
            child: Stack(alignment: Alignment.center, children: [
              const Icon(Icons.open_in_full_rounded, color: _gold, size: 30),
              Transform.translate(
                offset: Offset(-spread, 12),
                child: const Icon(Icons.touch_app_rounded,
                    color: Colors.white, size: 38),
              ),
              Transform.translate(
                offset: Offset(spread, -12),
                child: const Icon(Icons.touch_app_rounded,
                    color: _gold, size: 38),
              ),
            ]),
          );
        }
        return Transform.translate(
          offset: Offset(0, 8 + phase * 14),
          child: Icon(
            Icons.touch_app_rounded,
            color: _gold,
            size: 38 + phase * 5,
            shadows: const [Shadow(color: Colors.black, blurRadius: 9)],
          ),
        );
      },
    ),
  );

  Widget _card(BuildContext context, double maxHeight) {
    final tr = AppLanguage.tr;
    final last = _index == guideSteps.length - 1;
    final compact = maxHeight < 240;
    return Semantics(
      container: true,
      child: Directionality(
        textDirection: AppLanguage.direction,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
          child: Material(
            key: const ValueKey('editor-guide-card'),
            color: const Color(0xff142135),
            elevation: 16,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.all(compact ? 8 : 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Text('${_index + 1} / ${guideSteps.length}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: _gold,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    TextButton(
                      key: const ValueKey('guide-skip'),
                      onPressed: _close,
                      child: Text(tr('Skip guide')),
                    ),
                  ]),
                  Semantics(
                    label: tr('Guide progress'),
                    child: LinearProgressIndicator(
                      value: (_index + 1) / guideSteps.length,
                      color: _gold,
                      backgroundColor: const Color(0xff34445a),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  SizedBox(height: compact ? 4 : 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(_step.icon, color: _gold, size: 29),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(tr(_step.title),
                                    key: const ValueKey('guide-title'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                    )),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Text(tr(_step.description),
                              style: const TextStyle(color: Color(0xffe3e9f2),
                                  fontSize: 15, height: 1.45)),
                          if (_step.targets.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            if (_target == null)
                              Center(child: _hand(pinch: _step.pinch)),
                            Text(
                              tr(_target == null
                                  ? 'In the editor, look for this control.'
                                  : _step.pinch
                                      ? 'Practise the pinch gesture or tap Next.'
                                      : 'Tap the highlighted control to continue the lesson.'),
                              style: const TextStyle(color: _gold,
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 4 : 12),
                  Row(children: [
                    if (_index > 0)
                      TextButton(
                        key: const ValueKey('guide-back'),
                        onPressed: () => _go(_index - 1),
                        child: Text(tr('Guide back')),
                      ),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('guide-next'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: const Color(0xff101827),
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: () => _go(_index + 1),
                        child: Text(tr(last
                            ? 'Guide done'
                            : _index == 0 ? 'Start guide' : 'Guide next')),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SafeArea(
      child: LayoutBuilder(builder: (context, constraints) {
        final size = constraints.biggest;
        final target = _target;
        final above = target?.top ?? 0.0;
        final below = target == null ? 0.0 : size.height - target.bottom;
        final cardOnTop = above > below;
        final room = math.max(above, below) - 20;
        final leftRoom = target?.left ?? 0.0;
        final rightRoom = target == null ? 0.0 : size.width - target.right;
        final sideRoom = math.max(leftRoom, rightRoom) - 20;
        final separate = target != null && room >= 155;
        final side = !separate && target != null && sideRoom >= 190;
        final cardHeight = separate ? room : math.max(0.0, size.height - 20);
        return SizedBox.expand(
          key: _surface,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _SpotlightPainter(target)),
                ),
              ),
              if (target != null)
                Positioned.fromRect(
                  rect: target,
                  child: Semantics(
                    key: const ValueKey('guide-highlight'),
                    button: true,
                    label: trTarget(),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _go(_index + 1),
                      onScaleStart: _step.pinch ? (_) => _gestureChanged = false : null,
                      onScaleUpdate: _step.pinch ? (details) {
                        if ((details.scale - 1).abs() > .12 ||
                            details.focalPointDelta.distance > 8) {
                          _gestureChanged = true;
                        }
                      } : null,
                      onScaleEnd: _step.pinch ? (_) {
                        if (_gestureChanged) _go(_index + 1);
                      } : null,
                      child: IgnorePointer(
                        child: Center(child: _hand(pinch: _step.pinch)),
                      ),
                    ),
                  ),
                ),
              if (separate)
                Positioned(
                  left: 10,
                  right: 10,
                  top: cardOnTop ? 10 : target!.bottom + 10,
                  bottom: cardOnTop ? size.height - target!.top + 10 : 10,
                  child: Align(
                    alignment: cardOnTop ? Alignment.topCenter : Alignment.bottomCenter,
                    child: _card(context, cardHeight),
                  ),
                )
              else if (side)
                Positioned(
                  left: leftRoom > rightRoom ? 10 : target!.right + 10,
                  right: leftRoom > rightRoom ? size.width - target!.left + 10 : 10,
                  top: 10,
                  bottom: 10,
                  child: Align(
                    alignment: Alignment.center,
                    child: _card(context, cardHeight),
                  ),
                )
              else
                Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: _card(context, cardHeight),
                  ),
                ),
            ],
          ),
        );
      }),
    ),
  );

  String trTarget() => AppLanguage.tr(_step.title);
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.target);
  final Rect? target;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRect(Offset.zero & size);
    final rect = target;
    if (rect != null) {
      final rounded = RRect.fromRectAndRadius(rect, const Radius.circular(17));
      path.addRRect(rounded);
      path.fillType = PathFillType.evenOdd;
      canvas.drawPath(path, Paint()..color = const Color(0xd9000712));
      canvas.drawRRect(
        rounded,
        Paint()
          ..color = _gold.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawRRect(
        rounded,
        Paint()
          ..color = _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    } else {
      canvas.drawPath(path, Paint()..color = const Color(0xd9000712));
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.target != target;
}
