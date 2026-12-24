// The plates the entry screen opens on.
//
// Each plate is one of his pictures, drawn whole. The black bands the pictures
// carry above and below the drawing are covered at draw time with the paper's
// own colour, so the file is never touched and the drawing has no rectangle
// around it: the page and the screen are the same white.
//
// The ground takes the colour of the plate's own edge, measured once from the
// file and written down here beside it, and the ink follows the ground.

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'iso_frame.dart';

/// Which plate the screen opens on: the light one by day, a night one after
/// dark. Sunset is taken at 18:00 and sunrise at 06:00 — the app has no
/// location and no almanac, and an hour of error is not worth a permission.
int heroStartIndex(DateTime now) {
  final night = now.hour >= 18 || now.hour < 6;
  return night ? 1 : 0;
}

/// One plate: its file, the colour of its own edge, and where its drawing
/// starts and ends inside it.
class HeroPlate {
  const HeroPlate({
    required this.asset,
    required this.ground,
    required this.light,
    required this.contentTop,
    this.bandTop,
    this.bandBottom,
  });

  final String asset;

  /// The colour of the plate's own edge, and of the screen behind it.
  final Color ground;

  /// Whether the ink on this plate is light. True for a dark ground.
  final bool light;

  /// Where the drawing starts, as a fraction of the plate's own height.
  ///
  /// The three plates carry different amounts of black above the roof — 41%,
  /// 40% and 31% — so his name, placed by a fraction of the screen, would sit
  /// somewhere different on each one. Read from the picture, it sits the same
  /// distance above the roof on all three.
  final double contentTop;

  /// The band to paint over, as fractions of the plate's height. Null on a
  /// plate whose black is already the colour of the screen behind it.
  final double? bandTop;
  final double? bandBottom;
}

/// The plates, in the order they take turns.
///
/// As delivered, 720 x 1280 each, bands kept in the file:
///
/// | plate  | source         | paper / ground      | drawing rows |
/// |--------|----------------|---------------------|--------------|
/// | day    | image-65b688e5 | #000000             | 520..1020    |
/// | night  | image-9fa99471 | #000000             | 517..1012    |
/// | sketch | image-2189a754 | #F8F8F8 (measured)  | 400..879     |
///
/// The sketch is the one that needs the cover: its bands are #000000 and its
/// paper is #F8F8F8, so on a white screen they would read as a black card
/// around a page. Covering rows 0..402 and 878..1280 with the paper's own
/// colour removes the card and leaves the drawing exactly where it was. The
/// cover overlaps two rows into the paper's blank margin on purpose, so no
/// antialiased grey survives at the join; the overlap cannot be seen because
/// it is the same colour as what it covers.
class HeroPlates {
  const HeroPlates._();

  /// The daylight plate.
  static const HeroPlate day = HeroPlate(
    asset: 'assets/brand/entry_hero_1_day.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.406,
  );

  /// The night plate.
  static const HeroPlate night = HeroPlate(
    asset: 'assets/brand/entry_hero_2_night.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.403,
  );

  /// The pencil drawing, on the paper's own white.
  static const HeroPlate sketch = HeroPlate(
    asset: 'assets/brand/entry_hero_3_sketch.webp',
    ground: Color(0xFFF8F8F8),
    light: false,
    contentTop: 0.3125,
    bandTop: 402 / 1280,
    bandBottom: 878 / 1280,
  );

  static const List<HeroPlate> all = [day, night, sketch];

  /// Every plate is 720 x 1280 as delivered.
  static const double aspect = 16 / 9;

  /// The colour the screen goes while one plate is turning into the next.
  static const Color dip = Color(0xFF000000);

  /// The colour of the ground when the plates cannot be read at all.
  static const Color fallbackGround = Color(0xFF000000);
}

/// The hero slot: the plates on a slow rotation, each drawn whole, on a ground
/// that moves with them.
///
/// Every plate is precached before the first is shown, so none is ever seen
/// half-drawn. The timer stops when the app is not in front, and a device
/// that has asked for reduced motion gets one plate and no rotation.
///
/// When the plates cannot be loaded at all the slot falls back to [fallback],
/// the line drawing, so the screen is never empty and nothing throws.
class HeroRotator extends StatefulWidget {
  const HeroRotator({
    super.key,
    this.fallback = const IsoFrame(showDimensions: false),
    this.hold = const Duration(seconds: 5),
    this.fadeOut = const Duration(milliseconds: 160),
    this.dipHold = const Duration(milliseconds: 120),
    this.fadeIn = const Duration(milliseconds: 240),
    this.startIndex,
    this.plates = HeroPlates.all,
    this.loader,
    this.onPlateChanged,
    this.onTurn,
  });

  final Widget fallback;
  final Duration hold;

  /// The turn: out to black, a beat on black, in from black.
  ///
  /// Out and in are not the same length on purpose — the eye reads the shorter
  /// one as a disappearance and the longer one as an arrival. The beat between
  /// them is what makes the turn a cut rather than a fast crossfade: the plate
  /// is at zero opacity, the next one has not started, and the screen is the
  /// ground and nothing else.
  ///
  /// A straight crossfade was wrong here for a second reason: the sketch's
  /// paper starts at 31% of its height while the night plate's black runs to
  /// 40%, so half way through, white paper sat on top of black and the paper's
  /// lower edge cut the building in two.
  final Duration fadeOut;
  final Duration dipHold;
  final Duration fadeIn;

  /// Overrides the hour-based choice. Used by tests.
  final int? startIndex;

  /// The plates to rotate, in order.
  final List<HeroPlate> plates;

  /// How the plates are loaded before the first is shown.
  ///
  /// The device precaches every one of them, and that is the path that must
  /// stay. But `precacheImage` does not settle under the test binding, so a
  /// test that used it would never start the timer and would then assert
  /// against a rotator that had not rotated. This is the seam: a test injects
  /// a loader that completes at once, and the timer starts through exactly the
  /// code the device runs. It is not a switch for production.
  final Future<void> Function(BuildContext context, List<HeroPlate> plates)?
  loader;

  /// Told the new index whenever the plate turns, so the ink above it can
  /// follow the ground underneath it.
  final ValueChanged<int>? onPlateChanged;

  /// Told when the turn starts (false) and when the next plate is up (true),
  /// so the type can go with it instead of hanging over an empty screen.
  final ValueChanged<bool>? onTurn;

  @override
  State<HeroRotator> createState() => _HeroRotatorState();
}

class _HeroRotatorState extends State<HeroRotator> with WidgetsBindingObserver {
  late int _i = widget.startIndex ?? heroStartIndex(DateTime.now());
  bool _ready = false;
  bool _failed = false;
  bool _visible = true;

  /// The colour actually behind the plate. It stays the plate's own while the
  /// plate fades out, drops to black at the swap where nothing is visible, and
  /// comes up to the next plate's colour as that plate rises.
  late Color _ground = _plate.ground;
  Timer? _timer;
  Timer? _swap;

  HeroPlate get _plate => widget.plates[_i % widget.plates.length];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _precache());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _swap?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  static Future<void> _precacheAll(
    BuildContext context,
    List<HeroPlate> plates,
  ) async {
    for (final p in plates) {
      await precacheImage(AssetImage(p.asset), context);
    }
  }

  Future<void> _precache() async {
    final load = widget.loader ?? _precacheAll;
    try {
      await load(context, widget.plates);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted) return;
    setState(() => _ready = true);
    _start();
  }

  void _start() {
    _timer?.cancel();
    if (!_ready || _failed) return;
    // A device that has turned animation off gets one plate, still.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _arm();
  }

  /// One turn per hold, re-armed when the plate is on screen again. A periodic
  /// timer measured the hold from the moment the previous turn started, so the
  /// crossfade ate into the time the plate was actually visible: after two
  /// turns the plate was going out again 0.3 s after it had arrived.
  void _arm() {
    _timer?.cancel();
    _timer = Timer(widget.hold, _advance);
  }

  /// Out to black, swap at the bottom, in from black.
  void _advance() {
    if (!mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      setState(() => _i = (_i + 1) % widget.plates.length);
      widget.onPlateChanged?.call(_i);
      _arm();
      return;
    }
    // 1. the plate goes out, and the type with it.
    setState(() => _visible = false);
    widget.onTurn?.call(false);
    _swap?.cancel();
    // 2. at zero opacity the picture is swapped. Nothing is visible, so the
    //    swap cannot be seen and no frame ever holds two plates at once.
    _swap = Timer(widget.fadeOut, () {
      if (!mounted) return;
      setState(() {
        _i = (_i + 1) % widget.plates.length;
        _ground = HeroPlates.dip;
      });
      widget.onPlateChanged?.call(_i);
      // 3. the beat on black, then the next plate rises.
      _swap = Timer(widget.dipHold, () {
        if (!mounted) return;
        setState(() {
          _visible = true;
          _ground = _plate.ground;
        });
        widget.onTurn?.call(true);
        _arm();
      });
    });
  }

  /// A plate whose bands are painted out is clipped to its drawing rather
  /// than covered: a cover would have to sit on top of the picture, and while
  /// the plate is fading the black band underneath would show through it as a
  /// faint rectangle. Clipped, the band is simply not drawn and the ground is
  /// what is there.
  Widget _clipped({
    required double? top,
    required double? bottom,
    required double drawnTop,
    required double drawnHeight,
    required Widget child,
  }) {
    if (top == null || bottom == null) return child;
    return ClipRect(
      clipper: _BandClipper(
        from: drawnTop + top * drawnHeight,
        to: drawnTop + bottom * drawnHeight,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    if (!_ready) {
      // Nothing is shown until every plate is in memory.
      return ColoredBox(color: _plate.ground);
    }
    return AnimatedContainer(
      // Instant at the swap — nothing is visible there, and a ground that
      // dawdled would leave a grey wash where the black beat should be. Slow
      // on the way up, so a white page does not slam in behind its drawing.
      duration: _visible ? widget.fadeIn : Duration.zero,
      curve: Curves.easeInOut,
      // The turn goes through black, not through the next plate's ground: a
      // white page arriving out of black reads as a cut, and nothing is ever
      // seen dissolving into a shape it does not share.
      color: _ground,
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: _visible ? widget.fadeIn : widget.fadeOut,
        curve: _visible ? Curves.easeOut : Curves.easeIn,
        child: LayoutBuilder(
          builder: (context, box) {
            // Where the plate actually lands, under `contain`.
            final drawnHeight = math.min(
              box.maxHeight,
              box.maxWidth * HeroPlates.aspect,
            );
            final drawnTop = (box.maxHeight - drawnHeight) / 2;
            final top = _plate.bandTop;
            final bottom = _plate.bandBottom;
            return Stack(
              fit: StackFit.expand,
              children: [
                _clipped(
                  top: top,
                  bottom: bottom,
                  drawnTop: drawnTop,
                  drawnHeight: drawnHeight,
                  child: Image.asset(
                    _plate.asset,
                    key: ValueKey<int>(_i),
                    // Whole, never cropped. The plates are 9:16 and a phone is
                    // closer to 9:20, so `contain` leaves a strip above and
                    // below — and the strip is the plate's own colour, so the
                    // two meet without a seam. `cover` would instead scale the
                    // picture up by a fifth and cut the corner signature,
                    // which is his mark.
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stack) => widget.fallback,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Keeps only the strip of a plate that carries the drawing.
class _BandClipper extends CustomClipper<Rect> {
  const _BandClipper({required this.from, required this.to});

  final double from;
  final double to;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, from, size.width, to);

  @override
  bool shouldReclip(_BandClipper old) => old.from != from || old.to != to;
}
