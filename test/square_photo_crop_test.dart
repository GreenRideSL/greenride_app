import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/user/square_photo_crop_screen.dart';

Future<Uint8List> _photo(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(Colors.green, BlendMode.src);
  canvas.drawRect(
    Rect.fromLTWH(
      0,
      0,
      width > height ? 100 : width.toDouble(),
      height > width ? 100 : height.toDouble(),
    ),
    Paint()..color = Colors.red,
  );
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

Future<void> _waitForPhoto(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      if (button.onPressed != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  });
  expect(
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
    isNotNull,
  );
}

void main() {
  for (final size in [const Size(300, 100), const Size(100, 300)]) {
    testWidgets('Crops $size to a square using the selected pan and zoom', (
      tester,
    ) async {
      final bytes = await tester.runAsync(
        () => _photo(size.width.toInt(), size.height.toInt()),
      );
      Uint8List? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<Uint8List>(
                    MaterialPageRoute(
                      builder: (_) => SquarePhotoCropScreen(bytes: bytes!),
                    ),
                  );
                },
                child: const Text('Choose photo'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose photo'));
      await tester.pumpAndSettle();
      await _waitForPhoto(tester);
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final zoom = size.width > size.height ? 2.0 : 1.0;
      // Move to the red end of the image, instead of accepting the center crop.
      viewer.transformationController!.value = Matrix4.diagonal3Values(
        zoom,
        zoom,
        1,
      );
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.text('Use photo'));
        for (var attempt = 0; attempt < 100 && result == null; attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(result!);
        try {
          final image = (await codec.getNextFrame()).image;
          try {
            expect(image.width, (100 / zoom).round());
            expect(image.width, image.height);
            final pixels = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            final center =
                (image.height ~/ 2 * image.width + image.width ~/ 2) * 4;
            expect(
              pixels!.getUint8(center),
              244,
            ); // Material red, rather than green.
            expect(pixels.getUint8(center + 1), 67);
          } finally {
            image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Cancelling crop returns no replacement photo', (tester) async {
    final bytes = await tester.runAsync(() => _photo(300, 100));
    Uint8List? result;
    var returned = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<Uint8List>(
                  MaterialPageRoute(
                    builder: (_) => SquarePhotoCropScreen(bytes: bytes!),
                  ),
                );
                returned = true;
              },
              child: const Text('Choose photo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    await _waitForPhoto(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
