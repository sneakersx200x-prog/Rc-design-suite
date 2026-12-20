// Three splash directions, built on the same tokens, for him to pick one.
//
// A  Hero: the photograph, scrimmed, with the mark and the name on a glass
//    panel. The photograph is a crop of his own mockup, so it is soft by
//    nature; a full-resolution hero would need the file he used.
// B  Night: no photograph. A deep navy gradient with a single soft glow, the
//    mark large and centred, the same glass panel.
// C  Blueprint: a structural grid drawn behind the mark, the way a drawing
//    sheet is laid out, with the name on a glass plate at the foot.

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.padding = const EdgeInsets.all(MSpace.xl)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlowButton extends StatelessWidget {
  const _GlowButton({required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: MColors.blue600.withValues(alpha: 0.55),
              blurRadius: 28,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: onPressed ?? () {},
          style: FilledButton.styleFrom(
            backgroundColor: MColors.blue600,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
            const SizedBox(width: MSpace.sm),
            const Icon(Icons.arrow_forward, size: 20),
          ]),
        ),
      ),
    );
  }
}

const _wordmark = TextStyle(
    fontSize: 38, fontWeight: FontWeight.w700, color: Colors.white, height: 1.05, letterSpacing: -0.8);
const _tagline = TextStyle(fontSize: 14, color: Color(0xFFC7D4E4), height: 1.4);
const _micro = TextStyle(
    fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8CA0B8), letterSpacing: 1.6);

/// A. The photograph, scrimmed, with the identity on glass.
class SplashHero extends StatelessWidget {
  const SplashHero({super.key, this.onStart});
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MColors.navy950,
      body: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/brand/hero.jpg', fit: BoxFit.cover),
        // The scrim does the work: the photograph stays visible at the top and
        // the identity sits on navy at the bottom, where text has to be read.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCC06121F), Color(0x6606121F), Color(0xF206121F)],
              stops: [0.0, 0.42, 0.78],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(MSpace.xl, MSpace.xl, MSpace.xl, MSpace.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('ECP 203/2025', style: _micro),
              const Spacer(),
              _Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Image.asset('assets/brand/mark.png', width: 46, height: 46),
                    const SizedBox(width: MSpace.md),
                    const Expanded(child: Text('Monsha', style: _wordmark)),
                  ]),
                  const SizedBox(height: MSpace.md),
                  const Text('Structural design, computed from the workbook.', style: _tagline),
                ]),
              ),
              const SizedBox(height: MSpace.xl),
              _GlowButton(label: 'Get started', onPressed: onStart),
              const SizedBox(height: MSpace.lg),
              const Center(
                child: Text('WORKS OFFLINE  ·  THE WORKBOOK STAYS THE REFERENCE', style: _micro),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// B. No photograph: one deep gradient and one glow.
class SplashNight extends StatelessWidget {
  const SplashNight({super.key, this.onStart});
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MColors.navy950,
      body: Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF07172A), Color(0xFF0B2440), Color(0xFF071322)],
            ),
          ),
        ),
        Positioned(
          top: -120, right: -80,
          child: Container(
            width: 340, height: 340,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                MColors.blue600.withValues(alpha: 0.42),
                MColors.blue600.withValues(alpha: 0.0),
              ]),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(MSpace.xl, MSpace.xl, MSpace.xl, MSpace.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('ECP 203/2025', style: _micro),
              const Spacer(),
              Center(child: Image.asset('assets/brand/mark.png', width: 128, height: 128)),
              const SizedBox(height: MSpace.xl),
              const Text('Monsha', textAlign: TextAlign.center, style: _wordmark),
              const SizedBox(height: MSpace.sm),
              const Text('Structural design, computed from the workbook.',
                  textAlign: TextAlign.center, style: _tagline),
              const Spacer(),
              _GlowButton(label: 'Get started', onPressed: onStart),
              const SizedBox(height: MSpace.lg),
              const Center(
                child: Text('WORKS OFFLINE  ·  THE WORKBOOK STAYS THE REFERENCE', style: _micro),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// C. A drawing sheet: the grid a section is set out on.
class SplashBlueprint extends StatelessWidget {
  const SplashBlueprint({super.key, this.onStart});
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06121F),
      body: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: _GridPainter()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(MSpace.xl, MSpace.xl, MSpace.xl, MSpace.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: const [
                Text('MONSHA', style: _micro),
                Spacer(),
                Text('ECP 203/2025', style: _micro),
              ]),
              const Spacer(),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(MSpace.xl),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.04),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: Image.asset('assets/brand/mark.png', width: 96, height: 96),
                ),
              ),
              const Spacer(),
              _Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Monsha', style: _wordmark),
                  const SizedBox(height: MSpace.sm),
                  const Text('Structural design, computed from the workbook.', style: _tagline),
                  const SizedBox(height: MSpace.lg),
                  _GlowButton(label: 'Get started', onPressed: onStart),
                ]),
              ),
              const SizedBox(height: MSpace.lg),
              const Center(
                child: Text('WORKS OFFLINE  ·  THE WORKBOOK STAYS THE REFERENCE', style: _micro),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final accent = Paint()
      ..color = MColors.blue600.withValues(alpha: 0.35)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, size.height * 0.32), Offset(size.width, size.height * 0.32), accent);
    canvas.drawLine(Offset(size.width * 0.22, 0), Offset(size.width * 0.22, size.height), accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
