// The mark and the drawing it turns over to are the same size, measured on the
// pixels that were drawn and not on the arithmetic that decided them.
//
// The test this replaces multiplied the files' ink heights by the layout's own
// fit scale, so it agreed with the layout by construction: it passed while the
// drawing was 22 % taller than the logo on the screen. It now renders the
// screen at 1080 wide, reads the box the two pictures are drawn in, and
// measures the ink in that box - the same measurement the reviewer made on the
// frames, on the same pixels.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/start_screen.dart';

/// The ink box of one rendered frame: the pixels that are not the black ground.
({int width, int height, double cx, double cy}) _inkBox(
  ByteData data,
  int w,
  int h,
) {
  final px = data.buffer.asUint8List();
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      // The ground is #000000. 45 is the reviewer's threshold.
      if (px[i] + px[i + 1] + px[i + 2] <= 45) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  return (
    width: maxX - minX + 1,
    height: maxY - minY + 1,
    cx: (minX + maxX) / 2,
    cy: (minY + maxY) / 2,
  );
}

Future<({int width, int height, double cx, double cy})> _capture(
  WidgetTester tester,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(kMarkCanvasKey),
  );
  late ByteData data;
  late int w, h;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    w = image.width;
    h = image.height;
    data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  return _inkBox(data, w, h);
}

void main() {
  // The opening marks itself played for the whole run; a test that
  // leaves it set hands the next one a screen already introduced.
  setUp(() {
    StartIntro.playedThisRun = false;
  });

  testWidgets('the drawing\'s ink is the mark\'s ink, measured on the pixels', (
    tester,
  ) async {
    // 360 logical wide at DPR 3 is the 1080-wide screen the frames are cut
    // from, so a difference measured here is a difference he can see.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: StartScreen(playIntro: false),
      ),
    );
    // The cycle never settles - it is a three-second loop - so the frames are
    // pumped by hand: the mark at rest, then inside the drawing's hold.
    await tester.pump();
    // The pictures are decoded off the fake clock, so the real event loop has
    // to run before a frame carries them: a pump alone paints nothing.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();

    final mark = await _capture(tester);

    // The cycle holds the mark, then the drawing: four seconds each, with the
    // 600 ms turn between them. Halfway through the drawing's hold is inside it.
    await tester.pump(const Duration(milliseconds: 4000 + 600 + 2000));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
    final drawing = await _capture(tester);

    // The drawing is not the mark's twin in width - a building is not a letter -
    // but its height is what the switch reads as the same size.
    final heightGap = (drawing.height - mark.height).abs() / mark.height;
    expect(
      heightGap,
      lessThanOrEqualTo(0.03),
      reason:
          'the mark\'s ink is ${mark.height} px and the drawing\'s is '
          '${drawing.height} px at 1080 wide: ${(heightGap * 100).round()} % '
          'apart, and anything over 3 % reads as the picture changing size',
    );
    final dx = (drawing.cx - mark.cx).abs();
    final dy = (drawing.cy - mark.cy).abs();
    expect(
      dx <= 2 && dy <= 2,
      isTrue,
      reason:
          'the drawing\'s centre is (${drawing.cx}, ${drawing.cy}) and the '
          'mark\'s is (${mark.cx}, ${mark.cy}): ${dx.toStringAsFixed(1)} and '
          '${dy.toStringAsFixed(1)} px apart, and 2 px is the most the switch '
          'may move',
    );

    // The size the reviewer asked for, in the same pixels: the mark's ink is
    // 80 % of the 211 px it was at 540 wide, which is 169 px there and 338 at
    // 1080 - and both pictures are that size, not one of them.
    expect(
      mark.height,
      closeTo(2 * 169, 0.08 * 2 * 169),
      reason:
          'the mark\'s ink is ${mark.height} px at 1080 wide; 80 % of what it '
          'was is about 338 px',
    );
  });
}
