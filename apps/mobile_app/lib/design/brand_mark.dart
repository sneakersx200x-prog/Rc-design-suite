// The mark, drawn instead of loaded.
//
// It was a PNG: white on transparent, tinted with a colour filter. A filter on
// a white or transparent image returns nothing, and a PNG breaks at any size
// that is not the one it was cut at. Drawn, it takes the palette's ink like
// every other line on the page, it is sharp at any size, and it needs no asset.
//
// The mark is his: a heavy A with a tower's windows inside it, so the screen and
// the app icon read as one thing.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MarkPainter(color ?? context.palette.ink)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.scale(s);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.square
      ..color = ink;
    // The A: two legs, meeting at the top.
    canvas.drawPath(
      Path()
        ..moveTo(3.4, 21.2)
        ..lineTo(12.0, 3.2)
        ..lineTo(20.6, 21.2),
      line,
    );
    // Its crossbar, high enough to leave a tower below it.
    canvas.drawLine(const Offset(7.0, 11.6), const Offset(17.0, 11.6), line);
    // The windows: two rows of three, inside the legs.
    final win = Paint()..color = ink;
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 3; c++) {
        canvas.drawRect(
          Rect.fromLTWH(8.1 + c * 2.95, 13.7 + r * 3.1, 1.9, 2.0),
          win,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.ink != ink;
}
