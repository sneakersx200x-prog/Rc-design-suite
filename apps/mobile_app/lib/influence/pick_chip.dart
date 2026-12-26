import 'package:material_ui/material_ui.dart';

import '../design/system/tokens.dart';

/// One choice on a screen: a pill that is either chosen or not.
///
/// The three influence views each carried their own copy of this, and the
/// copies disagreed: two drew the chosen label in `Colors.white`, one in
/// `p.onBrand`. On the dark sheet the brand is the pale selection blue, so
/// white on it is white on near-white - the chosen state, the one a reader
/// needs most, was the one that could not be read.
///
/// So there is one widget, and it asks the palette for the ink that clears the
/// brand rather than naming a colour. A chip is also a thing a test can pump on
/// its own, which the private copies could not be.
class PickChip extends StatelessWidget {
  const PickChip({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    required this.palette,
    this.ltr = false,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;
  final Palette palette;

  /// A label made of a symbol and a number - "M -10 kN" - is laid out left to
  /// right whatever the page's direction is.
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.brand : p.surfaceAlt,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: on ? p.brand : p.border,
            width: on ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          textDirection: ltr ? TextDirection.ltr : null,
          style: TextStyle(
            color: on ? p.onBrand : p.textPrimary,
            fontSize: 11.5,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
