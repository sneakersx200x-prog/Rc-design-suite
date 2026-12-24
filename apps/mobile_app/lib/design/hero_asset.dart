// The plates the entry screen opens on.
//
// The pictures are drawn whole, and the type sits in the black they already
// carry above and below the building. Nothing is laid over the drawing: no
// scrim, no shadow, no plate, no gradient.
//
// Each plate carries the colour of its own edge, measured once from the file
// and written down here beside it. The screen's ground takes that colour, so
// the strip `contain` leaves above and below the picture is the picture's own
// black and the join cannot be seen. The ink follows the ground: light ink on
// a dark edge, dark ink on a light one.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'iso_frame.dart';

/// Which plate the screen opens on: the light one by day, a night one after
/// dark. Sunset is taken at 18:00 and sunrise at 06:00 — the app has no
/// location and no almanac, and an hour of error is not worth a permission.
int heroStartIndex(DateTime now) {
  final night = now.hour >= 18 || now.hour < 6;
  return night ? 1 : 0;
}

/// One plate, with the colour of its own outer edge.
///
/// [ground] is the median of the frame the picture's outer two per cent makes
/// — not the mean of the whole picture, which a building lit from below would
/// pull upwards, and not the mean of the frame either, because two of these
/// pictures have a gradient in it. The median is the colour the eye reads at
/// the edge, and it is the colour the strip beside it has to be.
class HeroPlate {
  const HeroPlate({
    required this.asset,
    required this.ground,
    required this.light,
    required this.contentTop,
  });

  final String asset;

  /// The measured edge colour. See the table in [HeroPlates].
  final Color ground;

  /// Whether the ink on this plate is light. True for a dark edge.
  final bool light;

  /// Where the picture's content starts, as a fraction of its own height.
  ///
  /// The three plates do not carry the same amount of black above the roof —
  /// 31%, 40% and 41% — so a name placed by a fraction of the screen would sit
  /// somewhere different on each one. Measured from the picture, it sits the
  /// same distance above the roof on all three.
  final double contentTop;
}

/// The plates, in the order they take turns.
///
/// Measured off the files as delivered, outer 2% frame, median per channel:
///
/// | plate  | 720x1280          | median  | mean    | dark share |
/// |--------|-------------------|---------|---------|------------|
/// | day    | image-65b688e5    | #000000 | #000000 | 100%       |
/// | night  | image-9fa99471    | #000000 | #000000 | 100%       |
/// | sketch | image-2189a754    | #000000 | #2E2E2E | 81%        |
///
/// Where the roof starts, also measured, as a fraction of the picture's own
/// height: 41% day, 40% night, 31% sketch.
///
/// The first two are pure black at the edge, so the strip `contain` leaves is
/// already the same colour and nothing had to change for them. The sketch is
/// the one that is not one colour: its top and bottom edges are black bands
/// and its side edges, at mid height, are white paper (#F8F8F8). Its median is
/// still black, because the bands are 62% of the height and the frame samples
/// them twice over — so by the rule the sketch grounds on black too, and its
/// white page reads as a page on a black card.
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

  /// The pencil drawing.
  static const HeroPlate sketch = HeroPlate(
    asset: 'assets/brand/entry_hero_3_sketch.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.312,
  );

  static const List<HeroPlate> all = [day, night, sketch];

  /// The colour of the ground when the plates cannot be read at all.
  static const Color fallbackGround = Color(0xFF000000);

  /// Width over height of every plate, as delivered: 720 x 1280.
  static const double aspect = 16 / 9;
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
    this.fadeOut = const Duration(milliseconds: 200),
    this.fadeIn = const Duration(milliseconds: 300),
    this.startIndex,
    this.plates = HeroPlates.all,
    this.loader,
    this.onPlateChanged,
  });

  final Widget fallback;
  final Duration hold;

  /// Out and in are not the same length on purpose. The eye reads the darker
  /// one as a disappearance and the longer one as an arrival, so the pair
  /// feels like a cut rather than a dissolve.
  ///
  /// The plate goes out to the ground and the next one comes up from it. A
  /// straight crossfade was wrong here: the sketch's paper starts at 31% of
  /// its height while the night plate's black runs to 40%, so half way
  /// through, white paper sat on top of black and the paper's lower edge cut
  /// the building in two. Passing through the ground removes the seam and the
  /// ghosting between any two plates.
  final Duration fadeOut;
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

  @override
  State<HeroRotator> createState() => _HeroRotatorState();
}

class _HeroRotatorState extends State<HeroRotator> with WidgetsBindingObserver {
  late int _i = widget.startIndex ?? heroStartIndex(DateTime.now());
  bool _ready = false;
  bool _failed = false;
  bool _visible = true;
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
      BuildContext context, List<HeroPlate> plates) async {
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
    _timer = Timer.periodic(widget.hold, (_) => _advance());
  }

  /// Out to the ground, swap at the bottom, in from the ground.
  void _advance() {
    if (!mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      setState(() => _i = (_i + 1) % widget.plates.length);
      widget.onPlateChanged?.call(_i);
      return;
    }
    setState(() => _visible = false);
    _swap?.cancel();
    _swap = Timer(widget.fadeOut, () {
      if (!mounted) return;
      setState(() {
        _i = (_i + 1) % widget.plates.length;
        _visible = true;
      });
      widget.onPlateChanged?.call(_i);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    if (!_ready) {
      // Nothing is shown until every plate is in memory.
      return ColoredBox(color: _plate.ground);
    }
    return AnimatedContainer(
      duration: widget.fadeIn,
      curve: Curves.easeInOut,
      color: _plate.ground,
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: _visible ? widget.fadeIn : widget.fadeOut,
        curve: _visible ? Curves.easeOut : Curves.easeIn,
        child: Image.asset(
          _plate.asset,
          key: ValueKey<int>(_i),
          // Whole, never cropped. The plates are 9:16 and a phone is closer to
          // 9:20, so `contain` leaves a strip of black above and below — and
          // the plates carry their own black bands, so the two blacks meet and
          // the strip is invisible. `cover` would instead scale the picture up
          // by a fifth and cut the corner signature, which is his mark.
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stack) => widget.fallback,
        ),
      ),
    );
  }
}
