// The hero on the entry screen: three rendered plates that take turns, and
// the line drawing the app already carries when none of them can be loaded.
//
// The drawing in iso_frame.dart is line work at the device's own resolution.
// It cannot hold a rendered image's light and reflection, so the plates are
// shipped as assets and drawn here instead. The drawing stays as the
// fallback, not as a second design.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'iso_frame.dart';

/// The plate the entry screen opens on, chosen by the hour: the night render
/// after sunset, the board in daylight.
///
/// [now] is a parameter so the choice can be tested without waiting for
/// evening. Sunset is taken at 18:00 and sunrise at 06:00: the app has no
/// location and no almanac, and a plate that is one hour off is not worth a
/// permission prompt.
int heroStartIndex(DateTime now) {
  final night = now.hour >= 18 || now.hour < 6;
  return night ? 1 : 0;
}

/// The plates, in the order they take turns.
class HeroPlates {
  const HeroPlates._();

  /// The whole board: the render, the plan, the side view, the elevation and
  /// the signature. It says "engineering tool", which the render alone does
  /// not.
  static const String board = 'assets/brand/hero_entry.webp';

  /// The same building at night, with nothing else on it.
  static const String night = 'assets/brand/hero_entry_dark.webp';

  /// The same building in pencil, landscape.
  static const String sketch = 'assets/brand/hero_banner.webp';

  static const List<String> all = [board, night, sketch];

  /// The ground each plate sits on. The two renders are black pictures, so
  /// their ground is black and they have no edge; the sketch is a white
  /// sheet, so its ground is that sheet's own paper. The ground changes with
  /// the plate, in the same crossfade, which is why no band ever shows.
  static const List<Color> grounds = [
    Color(0xFF070707),
    Color(0xFF070707),
    Color(0xFFF8F8F8),
  ];
}

/// The hero slot: the plates on a slow rotation, one at a time.
///
/// Three rules hold the slot still while the pictures change:
///   * every plate is drawn [BoxFit.contain] inside the same box, so a
///     landscape sketch and a portrait board occupy the same area and the
///     screen cannot jump when one replaces the other;
///   * all three are precached before the first one is shown, so no plate is
///     ever seen half-loaded;
///   * the timer stops when the app is not in front, and a device that has
///     asked for reduced motion gets one plate and no rotation.
///
/// When a plate cannot be loaded at all the slot falls back to [fallback],
/// the line drawing, so the space is never an empty rectangle and nothing
/// throws.
class HeroRotator extends StatefulWidget {
  const HeroRotator({
    super.key,
    this.fallback = const IsoFrame(showDimensions: false),
    this.hold = const Duration(seconds: 5),
    this.fade = const Duration(milliseconds: 1200),
    this.startIndex,
  });

  final Widget fallback;
  final Duration hold;
  final Duration fade;

  /// Overrides the hour-based choice. Used by tests.
  final int? startIndex;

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

  Future<void> _precache() async {
    try {
      for (final a in HeroPlates.all) {
        await precacheImage(AssetImage(a), context);
      }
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
      setState(() => _i = (_i + 1) % HeroPlates.all.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;
    if (!_ready) {
      // Nothing is shown until every plate is in memory: a ground, not a
      // half-drawn picture.
      return ColoredBox(color: HeroPlates.grounds[_i]);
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
      // The ground travels with the plate, so the two crossfade as one
      // surface rather than a picture sliding over a colour.
      child: ColoredBox(
        key: ValueKey<int>(_i),
        color: HeroPlates.grounds[_i],
        child: Image.asset(
          HeroPlates.all[_i],
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stack) => widget.fallback,
        ),
      ),
    );
  }
}
