// The first screen: the picture, his name, one word to start, his credit.
//
// The picture fills the screen and nothing is laid over the drawing. The type
// sits in the black the pictures already carry — above the building and below
// it — which is why there is no scrim, no shadow and no plate behind it. The
// ink is light because the ground it lands on is black in every plate.

import 'package:material_ui/material_ui.dart';

import '../app_identity.dart';
import '../l10n.dart';
import '../ownership.dart';
import 'hero_asset.dart';

/// The ink the type is set in: light, because every plate is dark where the
/// type sits. It is a constant, not a computed tone, because the pictures are
/// composed so that the type never lands on the drawing.
const Color _ink = Color(0xFFF2F2F2);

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

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settle = CurvedAnimation(parent: _settle, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The picture, whole, and nothing over the drawing.
          const HeroRotator(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 18, 0, 22),
              child: FadeTransition(
                opacity: settle,
                child: Stack(
                  children: [
                    // His name, ink on the picture. Left is left in both
                    // languages: the logotype is Latin, and a masthead does
                    // not swap sides when the interface does.
                    Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 26),
                        child: Text(
                          kAppName,
                          style: const TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 13,
                            letterSpacing: 6,
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                    // One word to start, and his credit under it, centred on
                    // the bottom black. Centred rather than start-aligned
                    // because in an Arabic interface the start is the right,
                    // and a single word pushed right reads as a label for
                    // something rather than as the way in.
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StartWord(onStart: widget.onStart),
                            const SizedBox(height: 12),
                            const _Credit(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartWord extends StatelessWidget {
  const _StartWord({this.onStart});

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
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: _ink,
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
class _Credit extends StatelessWidget {
  const _Credit();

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
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10,
                height: 1.5,
                color: Color(0xCCF2F2F2),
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
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.35,
              color: Color(0x99F2F2F2),
            ),
          ),
        ),
      ],
    );
  }
}
