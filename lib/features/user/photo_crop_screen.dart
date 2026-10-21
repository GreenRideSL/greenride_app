import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';

/// A fixed viewport. Only the confirmed, cropped image leaves this page.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({
    super.key,
    required this.bytes,
    this.landscape = false,
  });

  final Uint8List bytes;
  final bool landscape;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final _transform = TransformationController();
  ui.Image? _image;
  String? _error;
  Size _viewport = Size.zero;
  double get _aspectRatio => widget.landscape ? 16 / 9 : 1;
  double _coverScale = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  Future<void> _decode() async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(widget.bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          // Bound decoded memory while retaining the original aspect ratio.
          final scale = math.min(
            1.0,
            2048 / math.max(descriptor.width, descriptor.height),
          );
          final codec = await descriptor.instantiateCodec(
            targetWidth: math.max(1, (descriptor.width * scale).round()),
            targetHeight: math.max(1, (descriptor.height * scale).round()),
          );
          try {
            final frame = await codec.getNextFrame();
            if (!mounted) {
              frame.image.dispose();
              return;
            }
            setState(() => _image = frame.image);
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to open this photo. Please choose another image.',
        );
      }
    }
  }

  void _reset() {
    final image = _image;
    if (image == null) return;
    _transform.value = Matrix4.translationValues(
      -((image.width * _coverScale) - _viewport.width) / 2,
      -((image.height * _coverScale) - _viewport.height) / 2,
      0,
    );
  }

  Future<void> _save() async {
    final image = _image;
    if (image == null || _saving || _viewport.isEmpty) return;
    setState(() => _saving = true);
    try {
      final topLeft = _transform.toScene(Offset.zero) / _coverScale;
      final cropWidth =
          (_viewport.width /
                  (_transform.value.getMaxScaleOnAxis() * _coverScale))
              .clamp(
                1.0,
                math.min(image.width, image.height * _aspectRatio).toDouble(),
              );
      final cropHeight = cropWidth / _aspectRatio;
      final source = Rect.fromLTWH(
        topLeft.dx.clamp(0.0, math.max(0.0, image.width - cropWidth)),
        topLeft.dy.clamp(0.0, math.max(0.0, image.height - cropHeight)),
        cropWidth,
        cropHeight,
      );
      // Bound upload size before Laravel compresses the photo to JPEG.
      // Multiples of 16 preserve an exact 16:9 ratio at every zoom level.
      final outputWidth = widget.landscape
          ? math.max(16, (math.min(960, cropWidth) / 16).floor() * 16)
          : math.min(512, cropWidth.round());
      final outputHeight = widget.landscape
          ? outputWidth ~/ 16 * 9
          : outputWidth;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      canvas.drawImageRect(
        image,
        source,
        Rect.fromLTWH(0, 0, outputWidth.toDouble(), outputHeight.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      try {
        final cropped = await picture.toImage(outputWidth, outputHeight);
        try {
          final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('Unable to encode photo');
          if (mounted) {
            Navigator.of(context).pop(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
          }
        } finally {
          cropped.dispose();
        }
      } finally {
        picture.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to crop this photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          title: const Text('Crop photo'),
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.darkText,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Reset crop',
              onPressed: _image == null || _saving ? null : _reset,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Text(
                  'Drag to move · Pinch to zoom\nYour photo will be cropped to '
                  '${widget.landscape ? 'landscape (16:9)' : 'a square (1:1)'}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.greyText,
                    height: 1.4,
                  ),
                ),
              ),
              Expanded(child: _buildEditor()),
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _image == null || _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Text('Use photo'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildEditor() {
    final image = _image;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (image == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGreen),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(
          1.0,
          math.min(
            constraints.maxWidth - 32,
            (constraints.maxHeight - 32) * _aspectRatio,
          ),
        );
        final viewport = Size(width, width / _aspectRatio);
        if (_viewport != viewport) {
          _viewport = viewport;
          _coverScale = math.max(
            width / image.width,
            viewport.height / image.height,
          );
          _reset();
        }
        return Center(
          child: SizedBox(
            width: viewport.width,
            height: viewport.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AbsorbPointer(
                  absorbing: _saving,
                  child: InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    alignment: Alignment.topLeft,
                    minScale: 1,
                    maxScale: 6,
                    child: RawImage(
                      image: image,
                      width: image.width * _coverScale,
                      height: image.height * _coverScale,
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
                const IgnorePointer(child: CustomPaint(painter: _CropGrid())),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CropGrid extends CustomPainter {
  const _CropGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .65)
      ..strokeWidth = 1;
    for (var index = 1; index <= 2; index++) {
      final x = size.width * index / 3;
      final y = size.height * index / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = AppColors.secondaryGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _CropGrid oldDelegate) => false;
}
