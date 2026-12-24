// The plates the entry screen opens on.
//
// The pictures are drawn whole, and the type sits in the black they already
// carry above and below the building. Nothing is laid over the drawing: no
// scrim, no shadow, no plate, no gradient.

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

/// The plates, in the order they take turns.
class HeroPlates {
  const HeroPlates._();

  /// The daylight plate.
  static const String day = 'assets/brand/entry_hero_1_day.webp';

  /// The night plate.
  static const String night = 'assets/brand/entry_hero_2_night.webp';

  /// The pencil drawing.
  static const String sketch = 'assets/brand/entry_hero_3_sketch.webp';

  static const List<String> all = [day, night, sketch];
}

/// The hero slot: the plates on a slow rotation, each drawn whole.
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
    this.fade = const Duration(milliseconds: 1200),
    this.startIndex,
    this.plates = HeroPlates.all,
    this.loader,
  });

  final Widget fallback;
  final Duration hold;
  final Duration fade;

  /// Overrides the hour-based choice. Used by tests.
  final int? startIndex;

  /// The plates to rotate, in order.
  final List<String> plates;

  /// How the plates are loaded before the first is shown.
  ///
  /// The device precaches every one of them, and that is the path that must
  /// stay. But `precacheImage` does not settle under the test binding, so a
  /// test that used it would never start the timer and would then assert
  /// against a rotator that had not rotated. This is the seam: a test injects
  /// a loader that completes at once, and the timer starts through exactly the
  /// code the device runs. It is not a switch for production.
  final Future<void> Function(BuildContext context, List<String> plates)? loader;

  @override
  State<HeroRotator> createState() => _HeroRotatorState();
}

class _HeroRotatorState extends State<HeroRotator> with WidgetsBindingObserver {
  late int _i = widget.startIndex ?? heroStartIndex(DateTime.now());
  bool _ready = false;
  bool _failed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _precache());
  }

  @override
  void dispose() {
    _timer?.cancel();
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
      BuildContext context, List<String> plates) async {
    for (final a in plates) {
      await precacheImage(AssetImage(a), context);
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
    _timer = Timer.periodic(widget.hold, (_) {
      if (!mounted) return;
      setState(() => _i = (_i + 1) % widget.plates.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    if (!_ready) {
      // Nothing is shown until every plate is in memory.
      return const ColoredBox(color: Colors.black);
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: still ? Duration.zero : widget.fade,
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      child: Image.asset(
        widget.plates[_i],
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
    );
  }
}
