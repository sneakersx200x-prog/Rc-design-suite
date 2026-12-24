// The hero as line work: an isometric reinforced-concrete frame, drawn at the
// device's own resolution so it is sharp at any DPI.
//
// Two versions for him to compare: the same frame over the photograph held
// back to a heavily blurred quarter, and the frame alone on the navy gradient.

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../ownership.dart';

import 'hero_asset.dart';
import 'tokens.dart';
import '../app_identity.dart';

class SplashVector extends StatefulWidget {
  const SplashVector({super.key, this.onStart, this.withPhoto = false});
  final VoidCallback? onStart;
  final bool withPhoto;

  @override
  State<SplashVector> createState() => _SplashVectorState();
}

class _SplashVectorState extends State<SplashVector>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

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
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF07172A),
                  Color(0xFF0B2440),
                  Color(0xFF050E19),
                ],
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
          const Positioned.fill(
            top: 24,
            bottom: 348,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              // The rendered hero when the asset is in the bundle; the line
              // drawing in its place when it is not.
              child: HeroAsset(),
            ),
          ),
          const CustomPaint(painter: _Backdrop()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    kAppName,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 11,
                      letterSpacing: 2.4,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF9FB3C8),
                    ),
                  ),
                  const Spacer(),
                  FadeTransition(
                    opacity: settle,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.96, end: 1.0).animate(settle),
                      child: const _Lockup(),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeTransition(
                    opacity: settle,
                    child: _Action(onPressed: widget.onStart),
                  ),
                  const SizedBox(height: 18),
                  // The notice is on the launch surface, exactly as he wrote it.
                  const FadeTransition(
                    opacity: kAlwaysCompleteAnimation,
                    child: OwnershipNotice(compact: true, onDark: true),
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

/// The blueprint grid and the corner ticks the sheet sits on. The drawing
/// itself is IsoFrame, so it stays sharp at any DPI.
class _Backdrop extends CustomPainter {
  const _Backdrop();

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

    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (var y = 96.0; y < size.height - 96; y += 64) {
      canvas.drawLine(Offset(0, y), Offset(9, y), tick);
    }
    for (final o in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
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
              color: const Color(0xFF06121F).withValues(alpha: 0.38),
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
                Row(
                  children: [
                    Image.asset('assets/brand/mark.png', width: 88, height: 88),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          kAppName,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 44,
                            height: 1.0,
                            letterSpacing: -1.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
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
                        fontFamilyFallback: ['NotoSansArabic'],
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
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
