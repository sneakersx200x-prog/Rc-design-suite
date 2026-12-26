// The splash, built to the standard he asked for.
//
// Four elements and nothing else: the photograph with its engineering overlay,
// the lockup on real glass, the primary action, and one micro label. The motion
// is real, not a still: the mark settles from 0.96 and fades in over 600 ms
// while the photograph drifts, slowly, for as long as the screen is open.

import 'dart:ui' as ui;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'tokens.dart';
import '../app_identity.dart';

const _display = TextStyle(
  fontFamily: 'Manrope',
  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
  fontSize: 40,
  height: lineHeight(1.02),
  letterSpacing: track(-1.4),
  fontWeight: FontWeight.w800,
  color: Colors.white,
);

const _micro = TextStyle(
  fontFamily: 'Manrope',
  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
  fontSize: 11,
  height: lineHeight(1.2),
  letterSpacing: track(2.4),
  fontWeight: FontWeight.w600,
  color: Color(0xFF9FB3C8),
);

class SplashPremium extends StatefulWidget {
  const SplashPremium({super.key, this.onStart});
  final VoidCallback? onStart;

  @override
  State<SplashPremium> createState() => _SplashPremiumState();
}

class _SplashPremiumState extends State<SplashPremium>
    with TickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _settle.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settle = CurvedAnimation(parent: _settle, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: MColors.navy950,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _drift,
            builder: (context, child) {
              final t = _drift.value;
              return Transform.scale(scale: 1.06 + 0.04 * t, child: child);
            },
            child: Image.asset('assets/brand/hero.jpg', fit: BoxFit.cover),
          ),
          // Colour grade: navy wash, darker at the foot where the lockup sits.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xE606121F),
                  Color(0x99102A47),
                  Color(0xFA06121F),
                ],
                stops: [0.0, 0.38, 0.72],
              ),
            ),
          ),
          // The blueprint grid, at 4%, so it reads as engineering.
          const CustomPaint(painter: _BlueprintOverlay()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(kAppName, style: _micro),
                  const Spacer(),
                  FadeTransition(
                    opacity: settle,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.96, end: 1.0).animate(settle),
                      child: const _GlassLockup(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: settle,
                    child: _PrimaryAction(onPressed: widget.onStart),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Real glass: 24 blur, a 1 px gradient border, an inner top highlight, and a
/// deep shadow so it sits above the photograph rather than on it.
class _GlassLockup extends StatelessWidget {
  const _GlassLockup();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1FFFFFFF), Color(0x05FFFFFF)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 60,
            offset: const Offset(0, 24),
          ),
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
              color: const Color(0xFF06121F).withValues(alpha: 0.34),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 16,
                  right: 16,
                  top: 0,
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/brand/mark.png',
                          width: 88,
                          height: 88,
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(kAppName, style: _display, maxLines: 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryAction extends StatefulWidget {
  const _PrimaryAction({this.onPressed});
  final VoidCallback? onPressed;

  @override
  State<_PrimaryAction> createState() => _PrimaryActionState();
}

class _PrimaryActionState extends State<_PrimaryAction> {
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
              BoxShadow(
                color: MColors.blue600.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 1,
                right: 1,
                top: 1,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('Get started'),
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: track(0.1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The grid, the dimension ticks, and the corner marks of a drawing sheet.
class _BlueprintOverlay extends CustomPainter {
  const _BlueprintOverlay();

  @override
  void paint(Canvas canvas, Size size) {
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
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.30)
      ..strokeWidth = 1.2;
    // Dimension ticks down the left edge, the way a section is dimensioned.
    for (var y = 96.0; y < size.height - 96; y += 64) {
      canvas.drawLine(Offset(0, y), Offset(10, y), tick);
    }
    // Corner marks.
    final corner = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.2;
    const arm = 14.0;
    for (final o in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final dx = o.dx == 0 ? arm : -arm;
      final dy = o.dy == 0 ? arm : -arm;
      canvas.drawLine(o, Offset(o.dx + dx, o.dy), corner);
      canvas.drawLine(o, Offset(o.dx, o.dy + dy), corner);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
