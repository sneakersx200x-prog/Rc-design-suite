// The hero on the entry screen: a raster asset when one has been supplied,
// and the line drawing the app already carries when it has not.
//
// The drawing in iso_frame.dart is line work at the device's own resolution.
// It cannot hold a rendered image's light and reflection, so when a rendered
// hero exists it is shipped as an asset and drawn here instead. The drawing
// stays as the fallback, not as a second design.

import 'package:material_ui/material_ui.dart';

import 'iso_frame.dart';

/// The slot the entry hero is drawn into.
///
/// [asset] is a path inside the bundle. When it resolves, the image fills the
/// width it is given and keeps its own aspect ratio; [BoxFit.scaleDown] means
/// it shrinks to fit and never scales above the pixels it was authored at, so
/// a 3x asset stays sharp and a small one is not blown up into mush.
///
/// When it does not resolve — the asset has not landed yet, or this build has
/// no such file — the slot falls back to [fallback]. A missing asset therefore
/// renders the line drawing rather than an empty rectangle, and never throws.
class HeroAsset extends StatelessWidget {
  const HeroAsset({
    super.key,
    this.asset = kHeroEntryAsset,
    this.fallback = const IsoFrame(showDimensions: false),
    this.alignment = Alignment.center,
  });

  /// Drop the rendered hero at this path and it is picked up with no code
  /// change: `assets/brand/` is already listed in pubspec.yaml.
  static const String kHeroEntryAsset = 'assets/brand/hero_entry.png';

  final String asset;
  final Widget fallback;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: BoxFit.scaleDown,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}
