import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';

/// A fixed square viewport. Only the confirmed, cropped image leaves this page.
class SquarePhotoCropScreen extends StatefulWidget {
  const SquarePhotoCropScreen({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<SquarePhotoCropScreen> createState() => _SquarePhotoCropScreenState();
}

class _SquarePhotoCropScreenState extends State<SquarePhotoCropScreen> {
  final _transform = TransformationController();
  ui.Image? _image;
  String? _error;
  double _side = 0;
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
      -((image.width * _coverScale) - _side) / 2,
      -((image.height * _coverScale) - _side) / 2,
      0,
    );
  }

  Future<void> _save() async {
    final image = _image;
    if (image == null || _saving || _side <= 0) return;
    setState(() => _saving = true);
    try {
      final topLeft = _transform.toScene(Offset.zero) / _coverScale;
      final cropSide =
          (_side / (_transform.value.getMaxScaleOnAxis() * _coverScale)).clamp(
            1.0,
            math.min(image.width, image.height).toDouble(),
          );
      final source = Rect.fromLTWH(
        topLeft.dx.clamp(0.0, image.width - cropSide),
        topLeft.dy.clamp(0.0, image.height - cropSide),
        cropSide,
        cropSide,
      );
      // A 512px avatar remains sharp and its PNG stays below PHP's common
      // 2 MB upload limit, even before the server compresses it to JPEG.
      final outputSide = math.min(512, cropSide.round());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      canvas.drawImageRect(
        image,
        source,
        Rect.fromLTWH(0, 0, outputSide.toDouble(), outputSide.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      try {
        final cropped = await picture.toImage(outputSide, outputSide);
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
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text(
                  'Drag to move · Pinch to zoom\nYour photo will be cropped to a square (1:1).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.greyText, height: 1.4),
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
        final side = math.max(
          1.0,
          math.min(constraints.maxWidth, constraints.maxHeight) - 32,
        );
        if (_side != side) {
          _side = side;
          _coverScale = side / math.min(image.width, image.height);
          _reset();
        }
        return Center(
          child: SizedBox.square(
            dimension: side,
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
      final offset = size.width * index / 3;
      canvas.drawLine(Offset(offset, 0), Offset(offset, size.height), grid);
      canvas.drawLine(Offset(0, offset), Offset(size.width, offset), grid);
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
