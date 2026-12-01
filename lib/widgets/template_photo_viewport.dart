import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/project_image.dart';

class PhotoViewportGeometry {
  const PhotoViewportGeometry._();

  static Size fittedImageSize(Size source, Size viewport, {BoxFit fit = BoxFit.contain}) {
    if (source.isEmpty || viewport.isEmpty) return Size.zero;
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
    final maxX = math.max(0.0, (fitted.width * safeScale - viewportSize.width) / 2);
    final maxY = math.max(0.0, (fitted.height * safeScale - viewportSize.height) / 2);
    return Offset(
      offset.dx.clamp(-maxX, maxX).toDouble(),
      offset.dy.clamp(-maxY, maxY).toDouble(),
    );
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
    this.scale = 1,
    this.offset = Offset.zero,
    this.minScale = 0.65,
    this.maxScale = 7,
    this.borderRadius = BorderRadius.zero,
    this.placeholder,
    this.onTap,
    this.onSelected,
    this.onTransform,
    this.semanticLabel,
    this.interactive = true,
    this.imageKey,
    this.imageBuilder,
  });

  final File? file;
  final Widget? background;
  final double scale;
  final Offset offset;
  final double minScale;
  final double maxScale;
  final BorderRadius borderRadius;
  final Widget? placeholder;
  final VoidCallback? onTap;
  final VoidCallback? onSelected;
  final void Function(double scale, Offset offset)? onTransform;
  final String? semanticLabel;
  final bool interactive;
  final Key? imageKey;
  final PhotoViewportImageBuilder? imageBuilder;

  @override
  State<TemplatePhotoViewport> createState() => _TemplatePhotoViewportState();
}

class _TemplatePhotoViewportState extends State<TemplatePhotoViewport> {
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  Size? _sourceSize;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocalPoint = Offset.zero;

  double get _min => widget.minScale.isFinite ? math.max(0.1, widget.minScale) : 1;
  double get _max => widget.maxScale.isFinite ? math.max(_min, widget.maxScale) : 7;
  double _scale(double value) => value.isFinite ? value.clamp(_min, _max).toDouble() : 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(covariant TemplatePhotoViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file?.path != widget.file?.path) {
      _sourceSize = null;
      _resolveImage();
    }
  }

  void _resolveImage() {
    final file = widget.file;
    final next = file == null ? null : projectImageProvider(file).resolve(createLocalImageConfiguration(context));
    if (next?.key == _imageStream?.key) return;
    _disconnect();
    if (next == null) return;
    _imageStream = next;
    final listener = ImageStreamListener((info, _) {
      try {
        if (!mounted || !identical(_imageStream, next)) return;
        final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
        if (_sourceSize != size) setState(() => _sourceSize = size);
      } finally {
        info.dispose();
      }
    }, onError: (error, stackTrace) {});
    _imageListener = listener;
    next.addListener(listener);
  }

  void _disconnect() {
    final listener = _imageListener;
    if (listener != null) _imageStream?.removeListener(listener);
    _imageStream = null;
    _imageListener = null;
  }

  @override
  void dispose() {
    _disconnect();
    super.dispose();
  }

  Widget _photo(Size viewport) {
    final file = widget.file!;
    final image = projectImage(
      file,
      key: widget.imageKey ?? ValueKey('template-photo-${file.path}'),
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => widget.placeholder ?? const SizedBox.expand(),
    );
    return widget.imageBuilder?.call(image, viewport) ?? image;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final viewport = constraints.biggest;
      final scale = _scale(widget.scale);
      final source = _sourceSize ?? viewport;
      final visibleOffset = widget.file == null
          ? Offset.zero
          : PhotoViewportGeometry.clampOffset(
              viewportSize: viewport,
              sourceSize: source,
              scale: scale,
              offset: widget.offset,
            );

      Widget content = ClipRRect(
        borderRadius: widget.borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.background != null) Positioned.fill(child: widget.background!),
            if (widget.file != null)
              ClipRect(
                child: Transform.translate(
                  offset: visibleOffset,
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.center,
                    child: _photo(viewport),
                  ),
                ),
              )
            else if (widget.placeholder != null)
              Positioned.fill(child: widget.placeholder!),
          ],
        ),
      );

      final canTransform = widget.interactive &&
          widget.file != null && widget.onTransform != null;
      if (widget.interactive && (widget.onTap != null || canTransform)) {
        content = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onScaleStart: canTransform ? (details) {
            _startScale = scale;
            _startOffset = visibleOffset;
            _startFocalPoint = details.localFocalPoint;
            widget.onSelected?.call();
          } : null,
          onScaleUpdate: canTransform ? (details) {
            final nextScale = _scale(_startScale * details.scale);
            final rawOffset = PhotoViewportGeometry.anchoredOffset(
              viewportSize: viewport,
              startScale: _startScale,
              startOffset: _startOffset,
              startFocalPoint: _startFocalPoint,
              currentFocalPoint: details.localFocalPoint,
              nextScale: nextScale,
            );
            final nextOffset = PhotoViewportGeometry.clampOffset(
              viewportSize: viewport,
              sourceSize: source,
              scale: nextScale,
              offset: rawOffset,
            );
            widget.onTransform!(nextScale, nextOffset);
          } : null,
          child: content,
        );
      }
      if (widget.semanticLabel == null) return content;
      return Semantics(label: widget.semanticLabel, button: widget.onTap != null, child: content);
    },
  );
}
