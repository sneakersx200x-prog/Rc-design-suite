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

import 'dart:async';
import '../design/tokens.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../l10n.dart';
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

/// The mark's key, so a test can find the one mark the screen draws.
const Key kMarkKey = ValueKey('start-mark');

/// The drawing the mark turns over to: his own picture, as it is.
///
/// It is the drawing he pointed at, not a redrawing of it - the lines, the
/// angles and the perspective are the file's. It sits on the black with no
/// plate, no tint and no crop, and the box it is drawn in is the mark's own, so
/// the switch cannot jump in size.
const String kDrawingAsset = 'assets/brand/start_drawing.png';
const Key kDrawingKey = ValueKey('start-drawing');

/// The scale his monogram is drawn at inside the box, so its ink is the mark's
/// ink.
///
/// The turn ends on his own animated monogram now (11e15bc5), and the two files
/// do not carry the same ink in the same box: drawn at BoxFit.contain in one
/// box, the mark's ink measured 286 px and the monogram's 261 at 1080 wide - 9 %
/// apart, where anything over 3 % reads as the picture changing size. The
/// monogram is therefore drawn 286 / 261 larger inside its own box, which is
/// the same measurement the constant this replaces carried (0.820, taken
/// against the grid drawing the turn used to end on). The picture is not
/// changed and not cropped - only how large it is drawn.
const double kLogoInkScale = 1.096;

/// The drawing's ink sits on the mark's own centre. It was 3.5 px high on a
/// 540-wide render of the old, 20 % larger box; at the box below the two centres
/// measured on the rendered pixels are on top of each other, so nothing is
/// shifted. The number stays a constant because it is a measurement, not a
/// preference, and start_mark_size_test.dart holds it.
const double kDrawingInkShiftDown = 0;

/// The box both pictures are drawn in, two thirds of the 180 x 210 it was.
///
/// At 540 wide the mark's ink was 211 px and the drawing's 258: the picture was
/// bigger than the logo beside it and the switch read as a jump, and both were
/// asked to come down to 169 px. The mark's file is 1024 square with its ink
/// 964 wide - 94.1 % of the file - so a 120 px box draws its ink at 112.9
/// logical px, which is 169 px on a 540-wide screen and 338 on a 1080-wide one.
/// The drawing's own scale holds the two inks equal inside the box.
const double kMarkBoxWidth = 120;
const double kMarkBoxHeight = 140;

/// The box the mark and the drawing are drawn in, keyed so a test can read its
/// pixels instead of trusting the layout arithmetic.
const Key kMarkCanvasKey = ValueKey('start-mark-canvas');

/// His own file, used as it is.
///
/// It is the logo he drew, not a drawing of it: re-drawing it - however close -
/// is a different logo, and he can see the difference. The file's own alpha is
/// zero over 89.6 % of its pixels (939,603 of 1,048,576, measured), so its
/// ground is already transparent and it sits on the black with no plate, no
/// edge and no square behind it. Nothing is stripped from it.
const String kMarkAsset = 'assets/brand/mark.png';

/// His monogram, animated, as the file he sent it in.
///
/// The grid drawing was mine; this is his own logo, and he asked for it in the
/// same place, at 220 to 240 wide. It is 440 x 297, so 236 wide reads at 159
/// high, and the animation is the file's own: an animated WebP plays itself in
/// `Image.asset`, and nothing in this screen drives it.
/// The same ninety frames, turned so the loop starts at frame 12.
///
/// His file's first frame is one of its dimmest (mean 47 of 255); frame 12 is
/// one of its brightest. Nothing is redrawn and no frame is dropped: the frames
/// are the same ninety in the same order, only the point the loop starts from
/// moved, so the screen opens on a lit monogram and the loop runs on as it did.
/// `assets/brand/am_logo_anim.webp` is his file exactly as he sent it.
const String kLogoAsset = 'assets/brand/am_logo_anim_start12.webp';
const Key kLogoKey = ValueKey('start-logo');
const double kLogoWidth = 178;
const double kLogoHeight = kLogoWidth * 297 / 440;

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

  /// True once the opening has finished. Before that the opening draws the
  /// mark itself, so the screen underneath must not draw a second one.
  bool _settled = false;

  /// The installed version, or null until the platform answers.
  ({String version, String build})? _installed;

  @override
  void initState() {
    super.initState();
    _readVersion();
    // Played once per launch: the flag is set before the first frame, so a
    // rebuild during the opening cannot start a second one.
    // The opening is gone. He asked for the screen that turns over to be still,
    // so there is nothing to play: the mark is the drawing from the first
    // frame. The flag is still marked, because the rest of the app reads it as
    // "this launch has been introduced".
    StartIntro.playedThisRun = true;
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
      showMark: !_play || _settled,
      settled: _settled || !_play,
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
          //
          // It is removed the moment it has finished. Left in place it keeps
          // drawing the mark at its last frame, over the mark the screen is now
          // turning - two logos on one axis, which is what a frame of the switch
          // showed.
          if (!_settled)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (context, _) {
                    if (_intro.isCompleted && !_settled) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _settled = true);
                      });
                    }
                    return _Opening(
                      t: _intro.value,
                      palette: p,
                      letterBox: _Content.letterBox(context),
                    );
                  },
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
    this.showMark = true,
    this.settled = false,
  });

  final SheetPalette palette;
  final ({String version, String build})? installed;
  final VoidCallback? onStart;

  /// False while the opening is drawing the mark itself.
  final bool showMark;

  /// True once the opening has finished and the mark may turn over.
  final bool settled;

  /// Where the mark sits: the logo's own 236 x 159, its centre at 42% of the
  /// screen's height, in the place the grid drawing was.
  static Rect letterBox(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const w = kLogoWidth;
    const h = kLogoHeight;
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
            child: !showMark
                ? const SizedBox.shrink()
                : _SwitchingMark(
                    palette: p,
                    started: settled,
                    onStart: onStart,
                  ),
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
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 34,
                    height: lineHeight(1),
                    letterSpacing: track(1.2),
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation('wght', 800)],
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  tr('Concrete structures design'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 13,
                    height: lineHeight(1.4),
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
          Positioned(
            left: 16,
            right: 16,
            bottom: 46,
            child: _OfflineLine(palette: p),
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
      label: tr('Start a design'),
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
                tr('Start a design'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 10,
          height: lineHeight(1.4),
          fontWeight: FontWeight.w500,
          color: palette.muted,
        ),
      ),
    );
  }
}

/// The one line under the button: it works with no connection, and the sums are
/// done in the app. The dot is a state - the app is usable on its own - and it
/// is the only green on the screen.
class _OfflineLine extends StatelessWidget {
  const _OfflineLine({required this.palette});

  final SheetPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: palette.online,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            // The word "offline" is not in the interface: he reads it as a
            // limitation rather than a promise. The line still says where the
            // arithmetic is, which is what it was there for.
            tr('The arithmetic is inside the app'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              fontWeight: FontWeight.w500,
              color: palette.label,
            ),
          ),
        ),
      ],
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
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9,
      height: lineHeight(1.5),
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

/// The opening: the letter turns on its axis to a line, and comes back as the
/// app's icon.
///
/// The mark at the start is the thin-stroke letter and the mark at the end is
/// the same path at the icon's own weight, which is the mark on his home screen.
/// Nothing else appears: no picture, no second drawing. The frames are the
/// specification's - 0-420 ms the turn, 420-840 ms the return - the horizontal
/// squash is `cos θ` because that is what turning a flat thing about its
/// vertical axis looks like, and the lean of up to three degrees at the halfway
/// point is what makes it read as a turn rather than a squeeze.
class _Opening extends StatelessWidget {
  const _Opening({
    required this.t,
    required this.palette,
    required this.letterBox,
  });

  final double t;
  final SheetPalette palette;
  final Rect letterBox;

  @override
  Widget build(BuildContext context) {
    final turn = const Interval(
      0,
      0.5,
      curve: Curves.easeInOutCubic,
    ).transform(t.clamp(0.0, 0.5) / 0.5);

    final theta = turn * math.pi / 2;
    final squash = math.cos(theta).abs();
    final tilt = t <= 0.5 ? -3.0 * math.sin(t / 0.5 * math.pi) : 0.0;

    // The squash returns as the mark comes back round, and the stroke grows
    // from the letter's hairline to the icon's weight over the same interval.
    final squashNow = t <= 0.5 ? squash.clamp(0.008, 1.0) : 1.0;

    return Stack(
      children: [
        Positioned(
          left: letterBox.left,
          top: letterBox.top,
          width: letterBox.width,
          height: letterBox.height,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateZ(tilt * math.pi / 180),
            child: Transform.scale(
              scaleX: squashNow,
              child: Image.asset(
                kMarkAsset,
                key: kMarkKey,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                errorBuilder: (context, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The mark at rest, turning over every three seconds between his letter and
/// the building it is a drawing of.
///
/// The cycle is 9200 ms: the mark still for 4000, a 600 turn, the other drawing
/// still for 4000, a 600 turn. He asked for four seconds between one turn and
/// the next, and the four seconds are the still time, not the whole cycle. The turn is the opening's own - the same axis, the
/// same `cos θ` squash, the same lean to three degrees and back - and it is
/// split the way a turn is: the drawing on show collapses to a line over the
/// first 300 ms, and the next one opens out of that line over the second 300.
///
/// There is no plate and no box: the mark turns on the black.
///
/// It runs on this screen only, it stops the moment he presses the button, and
/// with the system's animations off there is no turn and no alternation at all:
/// the mark is simply his letter, still.
class _SwitchingMark extends StatefulWidget {
  const _SwitchingMark({
    required this.palette,
    required this.started,
    this.onStart,
  });

  final SheetPalette palette;

  /// The opening has settled, so the alternation may begin.
  final bool started;

  final VoidCallback? onStart;

  @override
  State<_SwitchingMark> createState() => _SwitchingMarkState();
}

class _SwitchingMarkState extends State<_SwitchingMark>
    with SingleTickerProviderStateMixin {
  // The cycle is 9200 ms: the mark still for 4000, a 600 turn, the other
  // picture still for 4000, a 600 turn. He asked for four seconds between one
  // turn and the next, and the four seconds are the still time, not the cycle.
  static const Duration _cycle = Duration(milliseconds: 9200);

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: _cycle,
  );
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeStart();
  }

  @override
  void didUpdateWidget(covariant _SwitchingMark old) {
    super.didUpdateWidget(old);
    if (widget.started && !old.started) _maybeStart();
  }

  void _maybeStart() {
    if (!widget.started || _running) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _running = true;
    _clock.repeat();
  }

  void _stop() {
    _running = false;
    _clock.stop();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// The turn's angle at [ms] into the cycle, in radians, and which picture is
  /// on show. One function for both, so the swap and the angle cannot disagree.
  static ({double theta, bool building}) _stateAt(double ms) {
    const still = 4000.0, turn = 600.0, half = 300.0;
    final p = ms % 9200.0;
    double ramp(double x) {
      final v = (x / half).clamp(0.0, 1.0);
      return x < half
          ? (v < 0.5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3) / 2)
                .toDouble()
          : Curves.easeOutCubic.transform(v);
    }

    if (p < still) return (theta: 0, building: false);
    if (p < still + half) {
      return (theta: math.pi / 2 * ramp(p - still), building: false);
    }
    if (p < still + turn) {
      return (
        theta: math.pi / 2 * (1 - ramp(p - still - half)),
        building: true,
      );
    }
    final q = p - (still + turn);
    if (q < still) return (theta: 0, building: true);
    if (q < still + half) {
      return (theta: math.pi / 2 * ramp(q - still), building: true);
    }
    if (q < still + turn) {
      return (
        theta: math.pi / 2 * (1 - ramp(q - still - half)),
        building: false,
      );
    }
    return (theta: 0, building: false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ASTRUCT',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _stop();
          widget.onStart?.call();
        },
        // The box is the logo's own 236 x 159, in the place the grid drawing
        // was. The letter sits inside it at the height it has always had, so
        // the turn collapses to a line and opens out at the logo's width.
        child: SizedBox(
          width: kLogoWidth,
          height: kLogoHeight,
          child: Center(
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final state = _stateAt(_clock.value * 9200);
                final squash = math.cos(state.theta).abs().clamp(0.008, 1.0);
                final tilt = -3.0 * math.sin(state.theta);
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateZ(tilt * math.pi / 180),
                  child: Transform.scale(
                    scaleX: squash,
                    child: RepaintBoundary(
                      key: kMarkCanvasKey,
                      child: state.building
                          ? SizedBox(
                              width: kLogoWidth,
                              height: kLogoHeight,
                              child: Transform.scale(
                                scale: kLogoInkScale,
                                child: Image.asset(
                                  kLogoAsset,
                                  key: kLogoKey,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                  filterQuality: FilterQuality.medium,
                                  isAntiAlias: true,
                                  errorBuilder: (context, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            )
                          : SizedBox(
                              width: kLogoWidth,
                              height: kLogoHeight,
                              child: Image.asset(
                                kMarkAsset,
                                key: kMarkKey,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                isAntiAlias: true,
                                errorBuilder: (context, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
