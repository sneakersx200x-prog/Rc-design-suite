// The first screen: the letter, the name, one line, one button.
//
// The opening is a single move of the mark, played once per launch and never
// waited on. The letter turns about its own vertical axis until it is edge on,
// and the drawing of the building opens out of that edge and settles. The
// button works from the first frame: the opening is a layer above the content
// that takes no pointer, and nothing on this screen awaits it.
//
// The version is the installed one, read from the platform. A build number
// typed into the code is a claim about which binary is on the phone, and a
// claim that can be wrong is worse than a dash: when the platform does not
// answer, the line reads a dash.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../l10n.dart';
import 'mark_a.dart';
import 'tokens.dart';

/// The opening, once per launch of the app.
///
/// A screen that is rebuilt - a route popped back to, a theme switch - must not
/// replay it. The flag is the run's, not the widget's, so it survives the
/// widget being thrown away.
class StartIntro {
  const StartIntro._();
  static bool playedThisRun = false;
}

const Duration _introLength = Duration(milliseconds: 840);

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, this.onStart, this.playIntro = true});

  final VoidCallback? onStart;

  /// Tests turn the opening off so a screen can be read at rest.
  final bool playIntro;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: _introLength,
  );
  bool _play = false;

  /// The installed version, or null until the platform answers.
  ({String version, String build})? _installed;

  @override
  void initState() {
    super.initState();
    _readVersion();
    // Played once per launch: the flag is set before the first frame, so a
    // rebuild during the opening cannot start a second one.
    if (widget.playIntro && !StartIntro.playedThisRun) {
      StartIntro.playedThisRun = true;
      _play = true;
    }
  }

  Future<void> _readVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _installed = (
          version: info.version.isEmpty ? '—' : info.version,
          build: info.buildNumber.isEmpty ? '—' : info.buildNumber,
        );
      });
    } catch (_) {
      // No platform channel, or no package metadata: the line reads a dash.
      if (!mounted) return;
      setState(() => _installed = null);
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_play && !reduce) {
      _intro.forward();
    } else if (_play && reduce) {
      // Reduced motion: no turn and no tilt. The letter is simply replaced by
      // the drawing over 180 ms, and the screen at rest is the same screen.
      _play = false;
      StartIntro.playedThisRun = true;
      _intro.value = 1;
    }

    final content = _Content(
      palette: p,
      installed: _installed,
      onStart: widget.onStart,
    );

    if (!_play) {
      return Scaffold(backgroundColor: p.ground, body: content);
    }

    return Scaffold(
      backgroundColor: p.ground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          content,
          // The opening is above the content and takes no pointer: a tap in the
          // first 100 ms presses the button, and the opening carries on or is
          // overtaken by the next screen.
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _intro,
                builder: (context, _) => _Opening(
                  t: _intro.value,
                  palette: p,
                  letterBox: _Content.letterBox(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The letter, the name, the line, the button and the foot: everything the
/// screen says, at rest.
class _Content extends StatelessWidget {
  const _Content({
    required this.palette,
    required this.installed,
    this.onStart,
  });

  final SheetPalette palette;
  final ({String version, String build})? installed;
  final VoidCallback? onStart;

  /// Where the letter sits: 180 x 210, its centre at 42% of the screen's
  /// height. The opening is laid out on the same box, so the drawing opens
  /// where the letter was.
  static Rect letterBox(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const w = 180.0;
    final h = w * MarkA.design.height / MarkA.design.width;
    return Rect.fromLTWH(
      (size.width - w) / 2,
      size.height * 0.42 - h / 2,
      w,
      h,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final box = letterBox(context);
    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            left: box.left,
            top: box.top,
            width: box.width,
            height: box.height,
            child: const MarkAView(width: 180),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: box.bottom + 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'ASTRUCT',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 34,
                    height: 1,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation('wght', 800)],
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  tr('تصميم المنشآت الخرسانية'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 74,
            child: Center(
              child: _StartButton(palette: p, onStart: onStart),
            ),
          ),
          // The installed build, at the top right, in the dim grey the foot
          // used. It is the one line that says which binary is on the phone, and
          // it belongs where a reader looks for it rather than under his name.
          Positioned(
            top: 10,
            right: 16,
            child: _Build(palette: p, installed: installed),
          ),
          Positioned(left: 16, right: 16, bottom: 18, child: _Foot(palette: p)),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.palette, this.onStart});

  final SheetPalette palette;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('ابدأ تصميم'),
      child: SizedBox(
        width: 240,
        height: 52,
        child: Material(
          color: palette.brand,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onTap: onStart ?? () {},
            child: Center(
              child: Text(
                tr('ابدأ تصميم'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.ground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The installed build: the version and the build number the phone is running.
///
/// It is read from the platform, and a dash when the platform does not answer.
/// The dash stays in this line, in this corner: a line that moves when it has
/// nothing to say is a line a reader has to hunt for.
class _Build extends StatelessWidget {
  const _Build({required this.palette, required this.installed});

  final SheetPalette palette;
  final ({String version, String build})? installed;

  @override
  Widget build(BuildContext context) {
    final v = installed;
    final stamp = v == null ? '—' : 'v${v.version} · build ${v.build}';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        stamp,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 10,
          height: 1.4,
          fontWeight: FontWeight.w500,
          color: palette.muted,
        ),
      ),
    );
  }
}

/// His credit, once, at the foot.
class _Foot extends StatelessWidget {
  const _Foot({required this.palette});

  final SheetPalette palette;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9,
      height: 1.5,
      fontWeight: FontWeight.w500,
      color: palette.mutedDeep,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '© ${DateTime.now().year} Abdulrahman Mamdouh',
        maxLines: 1,
        style: style,
      ),
    );
  }
}

/// The opening: the letter turns on its axis to a line, and the drawing opens
/// out of that line.
///
/// The frames are the specification's: 0-420 ms the turn, 420-840 ms the
/// opening. The horizontal squash is `cos θ` because that is what turning a flat
/// thing about its vertical axis looks like, and the small tilt of up to three
/// degrees at the halfway point is what makes it read as a turn rather than a
/// squeeze.
class _Opening extends StatelessWidget {
  const _Opening({
    required this.t,
    required this.palette,
    required this.letterBox,
  });

  final double t;
  final SheetPalette palette;
  final Rect letterBox;

  static const _drawing = 'assets/brand/entry_hero_3_sketch.webp';

  @override
  Widget build(BuildContext context) {
    final turn = const Interval(
      0,
      0.5,
      curve: Curves.easeInOutCubic,
    ).transform(t.clamp(0.0, 0.5) / 0.5);
    final open = const Interval(
      0.5,
      1,
      curve: Curves.easeOutCubic,
    ).transform(((t - 0.5) / 0.5).clamp(0.0, 1.0));

    // The turn's own numbers: the angle, the squash, and the tilt.
    final theta = turn * math.pi / 2;
    final squash = math.cos(theta).abs().clamp(0.008, 1.0);
    final tilt = t <= 0.5 ? -3.0 * math.sin(t / 0.5 * math.pi) : 0.0;

    final letterOpacity = t <= 0.5
        ? 1.0
        : (1 - ((t - 0.5) / 0.25)).clamp(0.0, 1.0);
    final drawingOpacity = t <= 0.5
        ? 0.0
        : (t < 0.75
              ? 0.9 * ((t - 0.5) / 0.25)
              : (0.9 + 0.1 * ((t - 0.75) / 0.25)).clamp(0.0, 1.0));

    return Stack(
      children: [
        if (letterOpacity > 0)
          Positioned(
            left: letterBox.left,
            top: letterBox.top,
            width: letterBox.width,
            height: letterBox.height,
            child: Opacity(
              opacity: letterOpacity,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateZ(tilt * math.pi / 180)
                  ..rotateY(theta)
                  ..scaleByDouble(squash, 1.0, 1.0, 1.0),
                child: const MarkAView(width: 180),
              ),
            ),
          ),
        if (drawingOpacity > 0)
          Positioned(
            left: letterBox.left,
            top: letterBox.top,
            width: letterBox.width,
            height: letterBox.height,
            child: Opacity(
              opacity: drawingOpacity,
              // The drawing opens from the line: the box grows in width while
              // the picture inside keeps its own proportions, so nothing is
              // stretched and the drawing's colour is the drawing's colour.
              child: ClipRect(
                child: Align(
                  alignment: Alignment.center,
                  widthFactor: open.clamp(0.008, 1.0),
                  child: Image.asset(
                    _drawing,
                    fit: BoxFit.contain,
                    errorBuilder: (context, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
