// The first screen: the plate, then his name, the one action and his credit.
//
// The plate is a drawing that is read — a plan, an elevation and a signature
// live in it — so it is never covered: no scrim, no gradient, no type over it.
// The name and the action sit in their own bar underneath, on the surface.

import 'package:material_ui/material_ui.dart';

import '../app_identity.dart';
import '../l10n.dart';
import '../ownership.dart';
import 'hero_asset.dart';
import 'system/tokens.dart';

class SplashVector extends StatefulWidget {
  const SplashVector({super.key, this.onStart, this.withPhoto = false});

  final VoidCallback? onStart;

  /// Kept so callers do not break; the plate now carries the photography.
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
    final p = Palette.of(Theme.of(context).brightness);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The plate, whole and uncovered.
            const Expanded(child: HeroRotator()),
            // Everything that is read as text lives down here, on its own
            // surface, and never over the drawing.
            FadeTransition(
              opacity: settle,
              child: _EntryBar(palette: p, dark: dark, onStart: widget.onStart),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryBar extends StatelessWidget {
  const _EntryBar({required this.palette, required this.dark, this.onStart});

  final Palette palette;
  final bool dark;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      color: p.surface,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 16, height: 2, color: p.accent),
              const SizedBox(width: 8),
              Text(
                tr('STRUCTURAL DESIGN'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 9,
                  letterSpacing: 2.2,
                  fontWeight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            kAppName,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 34,
              height: 1.0,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _StartAction(onStart: onStart),
          const SizedBox(height: 12),
          _Credit(dark: dark),
        ],
      ),
    );
  }
}

/// His line, once: the Arabic as he wrote it, the Latin under it in a smaller
/// size. Two lines, one block. The developer line and the build stamp are not
/// repeated here — the credit is one statement, and a screen that says the
/// same thing three times reads as clutter rather than as authorship.
class _Credit extends StatelessWidget {
  const _Credit({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final primary = dark ? const Color(0xFFE8EFF8) : p.textPrimary;
    final secondary = dark ? const Color(0xFF9FB3C8) : p.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Each credit line is one line at any width: it shrinks to fit rather
        // than wrapping, so the block stays two lines on a 320 and on a 430.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              Ownership.creditAr,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                height: 1.5,
                color: primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            Ownership.creditEn,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.35,
              color: secondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _StartAction extends StatelessWidget {
  const _StartAction({this.onStart});

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ink = p.brightness == Brightness.dark ? p.background : Colors.white;
    // "forward" is left in Arabic: an arrow that points the wrong way is an
    // instruction to walk the other way, not a style choice.
    final forward = Directionality.of(context) == TextDirection.rtl
        ? Icons.arrow_back
        : Icons.arrow_forward;
    return SizedBox(
      height: 54,
      child: Material(
        color: p.accent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onStart ?? () {},
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('Get started'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(forward, size: 18, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
