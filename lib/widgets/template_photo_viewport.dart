import 'dart:io';
import 'dart:math' as math;
import 'dart:async';
import '../services/face_centering.dart';
import 'package:flutter/material.dart';
import '../services/project_image.dart';

class PhotoViewportGeometry {
  const PhotoViewportGeometry._();

  static Size fittedImageSize(Size source, Size viewport, {BoxFit fit = BoxFit.contain}) {
    if (source.isEmpty || viewport.isEmpty) return Size.zero;
    if (fit == BoxFit.cover) {
      return source * math.max(viewport.width / source.width, viewport.height / source.height);
    }
    return applyBoxFit(fit, source, viewport).destination;
  }

  static Offset clampOffset({
    required Size viewportSize,
    required Size sourceSize,
    required double scale,
    required Offset offset,
    BoxFit fit = BoxFit.contain,
  }) {
    if (viewportSize.isEmpty || sourceSize.isEmpty) return Offset.zero;
    final safeScale = scale.isFinite ? math.max(0.0, scale) : 1.0;
    final fitted = fittedImageSize(sourceSize, viewportSize, fit: fit);
    // Below the default full-image fit, allow positioning in the spare
    // space without clipping any edge. Above it, allow every cropped edge
    // to be brought back to the viewport boundary.
    double travel(double image, double window) {
      final overflow = image * safeScale - window;
      return (safeScale < 1 ? overflow.abs() : math.max(0.0, overflow)) / 2;
    }
    final maxX = travel(fitted.width, viewportSize.width);
    final maxY = travel(fitted.height, viewportSize.height);
    return Offset(
      offset.dx.clamp(-maxX, maxX).toDouble(),
      offset.dy.clamp(-maxY, maxY).toDouble(),
    );
  }

  /// Fit a detected face with breathing room, using the real photo aperture
  /// (including decorative insets) and the existing pan/zoom constraints.
  static ({double scale, Offset offset})? faceTransform({
    required Size viewportSize,
    required Size sourceSize,
    required Rect face,
    required BoxFit fit,
    required double minScale,
    required double maxScale,
  }) {
    final normalized = primaryFace([face]);
    if (normalized == null || viewportSize.isEmpty || sourceSize.isEmpty ||
        !viewportSize.isFinite || !sourceSize.isFinite ||
        !minScale.isFinite || !maxScale.isFinite ||
        minScale <= 0 || maxScale < minScale) return null;
    final fitted = fittedImageSize(sourceSize, viewportSize, fit: fit);
    // Keep the head comfortably inside the frame and limit enlargement of
    // tiny/distant faces. Never exceed the existing manual zoom range.
    final upper = math.max(minScale, math.min(maxScale, 3.5));
    final target = math.min(
      viewportSize.width * .46 / (fitted.width * normalized.width),
      viewportSize.height * .46 / (fitted.height * normalized.height),
    );
    final scale = target.clamp(minScale, upper).toDouble();
    final desired = Offset(
      (.5 - normalized.center.dx) * fitted.width * scale,
      (.5 - normalized.center.dy) * fitted.height * scale,
    );
    final offset = clampOffset(
      viewportSize: viewportSize,
      sourceSize: sourceSize,
      scale: scale,
      offset: desired,
      fit: fit,
    );
    return (scale: scale, offset: offset);
  }

  static Offset anchoredOffset({
    required Size viewportSize,
    required double startScale,
    required Offset startOffset,
    required Offset startFocalPoint,
    required Offset currentFocalPoint,
    required double nextScale,
  }) {
    if (viewportSize.isEmpty || startScale <= 0) return startOffset;
    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final anchor = startFocalPoint - center - startOffset;
    return currentFocalPoint - center - anchor * (nextScale / startScale);
  }
}

typedef PhotoViewportImageBuilder = Widget Function(Widget image, Size viewportSize);

class TemplatePhotoViewport extends StatefulWidget {
  const TemplatePhotoViewport({
    super.key,
    required this.file,
    this.background,
    this.fullBleed = true,
    this.coverInsetArea = false,
    this.scale = 1,
    this.offset = Offset.zero,
    this.minScale = 0.5,
    this.maxScale = 7,
    this.borderRadius = BorderRadius.zero,
    this.photoInsets = EdgeInsets.zero,
    this.placeholder,
    this.onPick,
    this.onSelected,
    this.onTransform,
    this.onTransformEnd,
    this.selected = false,
    this.semanticLabel,
    this.interactive = true,
    this.imageKey,
    this.imageBuilder,
    this.filterQuality = FilterQuality.high,
    this.faceCenteringSide,
  });

  final File? file;
  final Widget? background;
  final bool fullBleed;
  final bool coverInsetArea;
  final double scale;
  final Offset offset;
  final double minScale;
  final double maxScale;
  final BorderRadius borderRadius;
  /// Unobstructed photo area inside the decorative aperture.
  final EdgeInsets photoInsets;
  final Widget? placeholder;
  /// Used only for an empty slot. Existing photos are selected, not replaced.
  final VoidCallback? onPick;
  final VoidCallback? onSelected;
  final void Function(double scale, Offset offset)? onTransform;
  final VoidCallback? onTransformEnd;
  final String? semanticLabel;
  final bool interactive;
  final bool selected;
  final Key? imageKey;
  final PhotoViewportImageBuilder? imageBuilder;
  final FilterQuality filterQuality;
  /// Identifies the real A/B aperture; previews are outside the editor capture.
  final bool? faceCenteringSide;

  @override
  TemplatePhotoViewportState createState() => TemplatePhotoViewportState();
}

class TemplatePhotoViewportState extends State<TemplatePhotoViewport> {
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  int _imageGeneration = 0;
  Size? _sourceSize;
  Size? _viewportSize;
  int _manualRevision = 0;
  bool _centering = false;
  late double _localScale;
  late Offset _localOffset;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocalPoint = Offset.zero;

  bool get _cover => (widget.fullBleed || widget.coverInsetArea) && widget.imageBuilder == null;
  double get _min => _cover ? 1.0 : widget.minScale.isFinite ? math.max(0.1, widget.minScale) : 1;
  double get _max => widget.maxScale.isFinite ? math.max(_min, widget.maxScale) : 7;
  double _scale(double value) => value.isFinite ? value.clamp(_min, _max).toDouble() : 1;

  @override
  void initState() {
    super.initState();
    _localScale = _scale(widget.scale);
    _localOffset = widget.offset;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(covariant TemplatePhotoViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file?.path != widget.file?.path ||
        oldWidget.scale != widget.scale || oldWidget.offset != widget.offset ||
        oldWidget.interactive != widget.interactive ||
        oldWidget.photoInsets != widget.photoInsets ||
        oldWidget.fullBleed != widget.fullBleed ||
        oldWidget.coverInsetArea != widget.coverInsetArea ||
        oldWidget.minScale != widget.minScale ||
        oldWidget.maxScale != widget.maxScale ||
        (oldWidget.imageBuilder == null) != (widget.imageBuilder == null)) {
      _manualRevision++;
    }
    if (oldWidget.file?.path != widget.file?.path) {
      _sourceSize = null;
      _localScale = _scale(widget.scale);
      _localOffset = widget.offset;
      _resolveImage();
      return;
    }
    if (oldWidget.scale != widget.scale) {
      _localScale = _scale(widget.scale);
    }
    if (oldWidget.offset != widget.offset) {
      _localOffset = widget.offset;
    }
  }

  void _resolveImage() {
    final file = widget.file;
    final next = file == null
        ? null
        : projectImageProvider(file).resolve(createLocalImageConfiguration(context));
    if (next != null && identical(next, _imageStream)) return;

    final previousStream = _imageStream;
    final previousListener = _imageListener;
    if (previousStream != null && previousListener != null) {
      previousStream.removeListener(previousListener);
    }
    final generation = ++_imageGeneration;
    _imageStream = next;
    _imageListener = null;
    _sourceSize = null;
    if (next == null) return;

    final listener = ImageStreamListener((info, _) {
      try {
        final size = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
        if (mounted && generation == _imageGeneration && size != _sourceSize) {
          setState(() => _sourceSize = size);
        }
      } finally {
        // ImageStream hands each listener an owned ImageInfo handle.
        info.dispose();
      }
    }, onError: (error, stackTrace) {});
    _imageListener = listener;
    next.addListener(listener);
  }

  @override
  void dispose() {
    _imageGeneration++;
    final stream = _imageStream;
    final listener = _imageListener;
    if (stream != null && listener != null) {
      stream.removeListener(listener);
    }
    _imageStream = null;
    _imageListener = null;
    super.dispose();
  }

  /// One best-effort adjustment, never a continuing face lock. A delayed
  /// response cannot overwrite a new image, touch, switched template or crop.
  Future<FaceCenteringResult> centerFace(
    FaceCenteringDetector detector, {
    required bool Function() canApply,
    Duration timeBudget = const Duration(seconds: 4),
  }) async {
    if (timeBudget <= Duration.zero || _centering || widget.file == null || !widget.interactive ||
        widget.imageBuilder != null || widget.onTransform == null ||
        _viewportSize == null || !canApply()) {
      return FaceCenteringResult.canceled;
    }
    final stream = _imageStream;
    if (stream == null) return FaceCenteringResult.unavailable;
    final revision = _manualRevision;
    final generation = _imageGeneration;
    final viewport = _viewportSize!;
    final path = widget.file!.path;
    final elapsed = Stopwatch()..start();
    Duration remaining() {
      final left = timeBudget - elapsed.elapsed;
      if (left <= Duration.zero) throw TimeoutException('Face centering expired');
      return left;
    }
    bool current() => elapsed.elapsed < timeBudget &&
        mounted && revision == _manualRevision &&
        generation == _imageGeneration && _viewportSize == viewport &&
        widget.file?.path == path && widget.interactive &&
        widget.onTransform != null && widget.imageBuilder == null && canApply();
    _centering = true;
    final decoded = Completer<ImageInfo>();
    final listener = ImageStreamListener((info, _) {
      if (decoded.isCompleted) {
        info.dispose();
      } else {
        decoded.complete(info);
      }
    }, onError: (Object error, StackTrace? stack) {
      if (!decoded.isCompleted) decoded.completeError(error, stack);
    });
    ImageInfo? info;
    try {
      stream.addListener(listener);
      final ImageInfo received;
      try {
        received = await decoded.future.timeout(remaining());
        info = received;
      } finally {
        stream.removeListener(listener);
      }
      if (!current()) return FaceCenteringResult.canceled;
      final image = received.image;
      // The detector owns a separate image handle until its actual work
      // finishes; a timeout may return while native inference is still running.
      final detectionBudget = remaining();
      final detectionImage = image.clone();
      final prediction = Future<List<Rect>>.sync(
        () => detector.detect(detectionImage),
      ).whenComplete(detectionImage.dispose);
      final face = primaryFace(await prediction.timeout(detectionBudget));
      if (!current()) return FaceCenteringResult.canceled;
      if (face == null) return FaceCenteringResult.noFace;
      final transform = PhotoViewportGeometry.faceTransform(
        viewportSize: viewport,
        sourceSize: Size(image.width.toDouble(), image.height.toDouble()),
        face: face,
        fit: _cover ? BoxFit.cover : BoxFit.contain,
        minScale: _min,
        maxScale: _max,
      );
      if (transform == null) return FaceCenteringResult.unavailable;
      setState(() {
        _localScale = transform.scale;
        _localOffset = transform.offset;
      });
      widget.onTransform!(transform.scale, transform.offset);
      widget.onTransformEnd?.call();
      return FaceCenteringResult.centered;
    } catch (_) {
      return current() ? FaceCenteringResult.unavailable : FaceCenteringResult.canceled;
    } finally {
      info?.dispose();
      _centering = false;
    }
  }

  Widget _photo(Size viewport) {
    final file = widget.file!;
    final image = projectImage(
      file,
      key: widget.imageKey ?? ValueKey('template-photo-${file.path}'),
      fit: _cover ? BoxFit.cover : BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      filterQuality: widget.filterQuality,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => widget.placeholder ?? const SizedBox.expand(),
    );
    return widget.imageBuilder?.call(image, viewport) ?? image;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final aperture = constraints.biggest;
      final apertureRect = Offset.zero & aperture;
      final insetRect = widget.photoInsets.deflateRect(apertureRect);
      final photoRect = (_cover && widget.fullBleed) || insetRect.isEmpty ? apertureRect : insetRect;
      final viewport = photoRect.size;
      _viewportSize = viewport;
      final scale = _scale(_localScale);
      final source = _sourceSize ?? viewport;
      final fit = _cover ? BoxFit.cover : BoxFit.contain;
      final rendered = PhotoViewportGeometry.fittedImageSize(source, viewport, fit: fit);
      final visibleOffset = widget.file == null
          ? Offset.zero
          : PhotoViewportGeometry.clampOffset(
              viewportSize: viewport,
              sourceSize: source,
              fit: fit,
              scale: scale,
              offset: _localOffset,
            );

      Widget content = ClipRRect(
        borderRadius: widget.borderRadius,
        clipBehavior: Clip.hardEdge,
        child: ClipRect(
          child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.background != null) Positioned.fill(child: widget.background!),
            if (widget.file != null)
              Positioned.fromRect(
                rect: photoRect,
                child: ClipRect(
                  child: Transform.translate(
                    offset: visibleOffset,
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.center,
                      // Lay out the entire scaled source before clipping so
                      // dragging can reveal either edge even at minimum zoom.
                      child: _cover
                          ? OverflowBox(
                              alignment: Alignment.center,
                              minWidth: rendered.width,
                              maxWidth: rendered.width,
                              minHeight: rendered.height,
                              maxHeight: rendered.height,
                              child: _photo(viewport),
                            )
                          : _photo(viewport),
                    ),
                  ),
                ),
              )
            else if (widget.placeholder != null)
              Positioned.fill(child: widget.placeholder!),
          ],
          ),
        ),
      );

      final canTransform = widget.imageBuilder == null && widget.interactive &&
          widget.file != null && widget.onTransform != null;
      VoidCallback? onTap;
      if (widget.interactive) {
        final pick = widget.onPick;
        if (widget.file != null) {
          if (widget.imageBuilder == null) onTap = widget.onSelected;
        } else if (pick != null) {
          onTap = () {
            widget.onSelected?.call();
            pick();
          };
        }
      }
      if (onTap != null || canTransform) {
        content = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onScaleStart: canTransform ? (details) {
            _manualRevision++;
            _startScale = scale;
            _startOffset = visibleOffset;
            _startFocalPoint = details.localFocalPoint - photoRect.topLeft;
            widget.onSelected?.call();
          } : null,
          onScaleUpdate: canTransform ? (details) {
            _manualRevision++;
            final nextScale = _scale(_startScale * details.scale);
            final rawOffset = PhotoViewportGeometry.anchoredOffset(
              viewportSize: viewport,
              startScale: _startScale,
              startOffset: _startOffset,
              startFocalPoint: _startFocalPoint,
              currentFocalPoint: details.localFocalPoint - photoRect.topLeft,
              nextScale: nextScale,
            );
            final nextOffset = PhotoViewportGeometry.clampOffset(
              viewportSize: viewport,
              sourceSize: source,
              fit: fit,
              scale: nextScale,
              offset: rawOffset,
            );
            setState(() {
              _localScale = nextScale;
              _localOffset = nextOffset;
            });
            widget.onTransform!(nextScale, nextOffset);
          } : null,
          onScaleEnd: canTransform ? (_) => widget.onTransformEnd?.call() : null,
          child: content,
        );
      }
      // Invalidate pending centering as soon as a finger touches the photo,
      // before a drag or pinch wins Flutter's gesture arena.
      if (canTransform) {
        content = Listener(
          onPointerDown: (_) => _manualRevision++,
          child: content,
        );
      }
      if (widget.semanticLabel == null) return content;
      return Semantics(
        label: widget.semanticLabel,
        button: onTap != null,
        selected: widget.interactive && widget.file != null ? widget.selected : null,
        child: content,
      );
    },
  );
}
