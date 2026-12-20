// The hero as line work: an isometric reinforced-concrete frame, drawn at the
// device's own resolution so it is sharp at any DPI.
//
// Two versions for him to compare: the same frame over the photograph held
// back to a heavily blurred quarter, and the frame alone on the navy gradient.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class SplashVector extends StatefulWidget {
  const SplashVector({super.key, this.onStart, this.withPhoto = false});
  final VoidCallback? onStart;
  final bool withPhoto;

  @override
  State<SplashVector> createState() => _SplashVectorState();
}

class _SplashVectorState extends State<SplashVector> with SingleTickerProviderStateMixin {
  late final AnimationController _settle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settle = CurvedAnimation(parent: _settle, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: MColors.navy950,
      body: Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF07172A), Color(0xFF0B2440), Color(0xFF050E19)],
            ),
          ),
        ),
        if (widget.withPhoto)
          Opacity(
            opacity: 0.25,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Image.asset('assets/brand/hero.jpg', fit: BoxFit.cover),
            ),
          ),
        const CustomPaint(painter: _VectorHero()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('MONSHA',
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 11,
                      letterSpacing: 2.4,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF9FB3C8))),
              const Spacer(),
              FadeTransition(
                opacity: settle,
                child: ScaleTransition(
                  scale: Tween(begin: 0.96, end: 1.0).animate(settle),
                  child: const _Lockup(),
                ),
              ),
              const SizedBox(height: 26),
              FadeTransition(opacity: settle, child: _Action(onPressed: widget.onStart)),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// The frame, the glow, the grid and the dimension ticks, in one painter so
/// the whole hero is one pass and one shader.
class _VectorHero extends CustomPainter {
  const _VectorHero();

  @override
  void paint(Canvas canvas, Size size) {
    // Blueprint grid at 4%.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const step = 24.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // The frame's own bounds, so the glow sits behind it and the strokes fade
    // down the drawing rather than down the screen.
    final top = size.height * 0.16;
    final height = size.height * 0.46;
    final glowCentre = Offset(size.width / 2, top + height * 0.45);
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        MColors.blue600.withValues(alpha: 0.38),
        MColors.blue600.withValues(alpha: 0.0),
      ]).createShader(Rect.fromCircle(center: glowCentre, radius: size.width * 0.62));
    canvas.drawCircle(glowCentre, size.width * 0.62, glow);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.92), Colors.white.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, top - 30, size.width, height + 120));

    final u = size.width / 7.2;
    final origin = Offset(size.width / 2, top + height * 0.62);
    const bays = 2;
    Offset pt(int i, int j, double k) => Offset(
          origin.dx + (i - j) * u * 0.866,
          origin.dy + (i + j) * u * 0.5 - k * u * 0.92,
        );

    const levels = [0.0, 1.0, 2.0];
    // Columns.
    for (var i = 0; i <= bays; i++) {
      for (var j = 0; j <= bays; j++) {
        for (var l = 0; l < levels.length - 1; l++) {
          canvas.drawLine(pt(i, j, levels[l]), pt(i, j, levels[l + 1]), stroke);
        }
      }
    }
    // Beams at every level, and the slab edge at the top one.
    for (var l = 1; l < levels.length; l++) {
      final k = levels[l];
      for (var i = 0; i <= bays; i++) {
        for (var j = 0; j <= bays; j++) {
          if (i < bays) canvas.drawLine(pt(i, j, k), pt(i + 1, j, k), stroke);
          if (j < bays) canvas.drawLine(pt(i, j, k), pt(i, j + 1, k), stroke);
        }
      }
    }
    // A dimension line down the left, the way a section is dimensioned.
    final dim = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    final a = pt(0, bays, 0);
    final b = pt(0, 0, 0);
    canvas.drawLine(a, b, dim);
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (var y = 96.0; y < size.height - 96; y += 64) {
      canvas.drawLine(Offset(0, y), Offset(9, y), tick);
    }
    for (final o in [Offset.zero, Offset(size.width, 0), Offset(0, size.height), Offset(size.width, size.height)]) {
      final dx = o.dx == 0 ? 14.0 : -14.0;
      final dy = o.dy == 0 ? 14.0 : -14.0;
      canvas.drawLine(o, Offset(o.dx + dx, o.dy), tick);
      canvas.drawLine(o, Offset(o.dx, o.dy + dy), tick);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Lockup extends StatelessWidget {
  const _Lockup();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x24FFFFFF), Color(0x05FFFFFF)],
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 60, offset: const Offset(0, 24)),
        ],
      ),
      padding: const EdgeInsets.all(1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              color: const Color(0xFF06121F).withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Stack(children: [
              Positioned(
                left: 16, right: 16, top: 0,
                child: Container(height: 1, color: Colors.white.withValues(alpha: 0.22)),
              ),
              Row(children: [
                Image.asset('assets/brand/mark.png', width: 88, height: 88),
                const SizedBox(width: 16),
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Monsha',
                        maxLines: 1,
                        style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 44,
                            height: 1.0,
                            letterSpacing: -1.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatefulWidget {
  const _Action({this.onPressed});
  final VoidCallback? onPressed;

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onPressed ?? () {},
      child: AnimatedScale(
        scale: _down ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [MColors.blue500, Color(0xFF1257D6)],
            ),
            boxShadow: [
              BoxShadow(color: MColors.blue600.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 12)),
            ],
          ),
          child: Stack(children: [
            Positioned(
              left: 1, right: 1, top: 1,
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            const Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Get started',
                    style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
                SizedBox(width: 10),
                Icon(Icons.arrow_forward, size: 18, color: Colors.white),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
