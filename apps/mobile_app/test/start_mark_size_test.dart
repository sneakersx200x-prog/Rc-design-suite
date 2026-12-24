// The mark and the drawing it turns over to are the same size on the screen.
//
// Both are drawn in one 180 x 210 box, but a box is not ink: the logo's file
// carries space around its letter and the drawing is cropped to its own lines,
// so at one box the drawing came out taller and the switch jumped every three
// seconds. This measures both files' ink and holds the scale between them.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/start_screen.dart';

/// The ink's box inside a picture: the pixels that are not the ground.
Future<({int width, int height, int x, int y, int canvasW, int canvasH})>
_inkBox(ByteData bytes, {required bool byAlpha}) async {
  final codec = await ui.instantiateImageCodec(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final px = data!.buffer.asUint8List();
  var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final i = (y * image.width + x) * 4;
      final on = byAlpha
          ? px[i + 3] > 20
          : (px[i] + px[i + 1] + px[i + 2]) > 36;
      if (!on) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  return (
    width: maxX - minX + 1,
    height: maxY - minY + 1,
    x: minX,
    y: minY,
    canvasW: image.width,
    canvasH: image.height,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the drawing is shown at the mark\'s own ink height', () async {
    final mark = await _inkBox(
      await rootBundle.load('assets/brand/mark.png'),
      byAlpha: true,
    );
    final drawing = await _inkBox(
      await rootBundle.load(kDrawingAsset),
      byAlpha: false,
    );

    // Both fit a 180 x 210 box with BoxFit.contain, which is one scale per
    // picture: the smaller of the two ratios.
    double fit(
      ({int width, int height, int x, int y, int canvasW, int canvasH}) b,
    ) {
      final sx = 180 / b.canvasW, sy = 210 / b.canvasH;
      return sx < sy ? sx : sy;
    }

    final markInk = mark.height * fit(mark);
    final drawingInk = drawing.height * fit(drawing) * kDrawingInkScale;

    final difference = (drawingInk - markInk).abs() / markInk;
    expect(
      difference,
      lessThanOrEqualTo(0.03),
      reason:
          'the mark\'s ink is ${markInk.toStringAsFixed(1)} px and the '
          'drawing\'s is ${drawingInk.toStringAsFixed(1)} px: '
          '${(difference * 100).toStringAsFixed(1)} % apart',
    );
  });
}
