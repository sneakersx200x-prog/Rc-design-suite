// The first screen: the picture, his name, one word to start, his credit.
//
// The picture is drawn whole and nothing is laid over the drawing. The type
// sits in the black the pictures already carry — above the roof and below the
// building — which is why there is no scrim, no shadow and no plate behind it.
//
// His name is not pinned to the top of the screen. It sits a fixed distance
// above the roof, measured from the picture, so it is in the same place
// relative to the building on every plate: the three of them carry different
// amounts of black above the roof, and a name placed by a fraction of the
// screen would drift from one to the next.
//
// The ground is the plate's own edge colour, and the ink follows it: light ink
// on a dark edge, dark ink on a light one. Both move with the plate, over the
// same crossfade, so the ground cannot jump from black to white in one frame
// while the picture is still dissolving.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../app_identity.dart';
import '../l10n.dart';
import '../ownership.dart';
import 'hero_asset.dart';

/// The ink on a plate with a dark edge.
const Color _inkLight = Color(0xFFF2F2F2);

/// The ink on a plate with a light edge.
const Color _inkDark = Color(0xFF0E0E0E);

/// The gap between his name and the roof, in logical pixels.
const double _nameGap = 28;

class SplashVector extends StatefulWidget {
  const SplashVector({super.key, this.onStart, this.withPhoto = false});

  final VoidCallback? onStart;

  /// Kept so callers do not break; the plate carries the photography now.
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

  /// The plate the rotator is on. Fixed once here and handed to the rotator,
  /// so the ink and the ground can never disagree about which plate is up.
  late final int _start = heroStartIndex(DateTime.now());
  late int _i = _start;

  /// False while a plate is turning. The type goes with the picture: the turn
  /// passes through black, and type left hanging over an empty black card
  /// would be the only thing on screen that did not turn.
  bool _typeOn = true;

  static const Duration _fadeOut = Duration(milliseconds: 200);
  static const Duration _fadeIn = Duration(milliseconds: 300);

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settle = CurvedAnimation(parent: _settle, curve: Curves.easeOutCubic);
    final plate = HeroPlates.all[_i % HeroPlates.all.length];
    final target = plate.light ? _inkLight : _inkDark;
    return Scaffold(
      backgroundColor: HeroPlates.fallbackGround,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The picture, whole, on its own ground, and nothing over the
          // drawing.
          HeroRotator(
            startIndex: _start,
            onPlateChanged: (i) => setState(() => _i = i),
            onTurn: (on) => setState(() => _typeOn = on),
          ),
          Positioned.fill(
            child: FadeTransition(
              opacity: settle,
              child: AnimatedOpacity(
                opacity: _typeOn ? 1 : 0,
                duration: _typeOn ? _fadeIn : _fadeOut,
                curve: _typeOn ? Curves.easeOut : Curves.easeIn,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: target),
                  duration: _fadeIn,
                  curve: Curves.easeInOut,
                  builder: (context, ink, _) => _Type(
                    ink: ink ?? target,
                    plate: plate,
                    onStart: widget.onStart,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// His name over the roof, one word to start and his credit under the
/// building — all in one ink, no second tone.
class _Type extends StatelessWidget {
  const _Type({required this.ink, required this.plate, this.onStart});

  final Color ink;
  final HeroPlate plate;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // Where the picture actually is, under `contain`.
        final drawnHeight = math.min(
          box.maxHeight,
          box.maxWidth * HeroPlates.aspect,
        );
        final drawnTop = (box.maxHeight - drawnHeight) / 2;
        final roofTop = drawnTop + plate.contentTop * drawnHeight;
        return Stack(
          children: [
            // His name, a fixed distance above the roof. Anchored by its own
            // bottom edge so the text's height cannot move it.
            AnimatedPositioned(
              duration: _SplashVectorState._fadeIn,
              curve: Curves.easeInOut,
              left: 26,
              bottom: box.maxHeight - roofTop + _nameGap,
              // The wordmark as it was drawn on the first entry designs: set
              // solid at 34, tracked a hair, in the heaviest weight the family
              // has. `fontVariations` is not decoration — Manrope is one
              // variable file whose default instance is 200, so without it
              // Flutter draws the lightest weight and the word comes out thin.
              child: Text(
                kAppName,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 34,
                  height: lineHeight(1),
                  letterSpacing: track(1.2),
                  fontWeight: FontWeight.w800,
                  fontVariations: const [FontVariation('wght', 800)],
                  color: ink,
                ),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StartWord(ink: ink, onStart: onStart),
                        const SizedBox(height: 12),
                        _Credit(ink: ink),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StartWord extends StatelessWidget {
  const _StartWord({required this.ink, this.onStart});

  final Color ink;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('Get started'),
      child: InkWell(
        onTap: onStart ?? () {},
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            tr('Get started'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: track(0.2),
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// His line, once: the Arabic as he wrote it, the Latin under it in a smaller
/// size. Each line is a FittedBox with maxLines 1, so it shrinks rather than
/// wrapping and the build number cannot fall off the end.
///
/// Both lines are set in the same ink as his name — no second, dimmer tone.
class _Credit extends StatelessWidget {
  const _Credit({required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              Ownership.creditAr,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10,
                height: lineHeight(1.5),
                color: ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(
            Ownership.creditEn,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.35),
              color: ink,
            ),
          ),
        ),
      ],
    );
  }
}
