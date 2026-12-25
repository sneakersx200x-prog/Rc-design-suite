import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/system/tokens.dart';

/// A chosen pick is legible on the colour it is chosen in.
///
/// The member-load picks ("no load", "distributed -20", ...) drew their chosen
/// label in `Colors.white` over `p.brand`. On the dark sheet the brand is the
/// pale selection blue, so the chosen chip was white on near-white: the state a
/// reader needs most - the one that is set - was the one he could not read.
/// The palette already answers this with [Palette.onBrand], and two of the
/// three views used it.
double _contrast(int a, int b) {
  double lum(int v) {
    final c = v / 255.0;
    return c <= 0.03928
        ? c / 12.92
        : ((c + 0.055) / 1.055) * ((c + 0.055) / 1.055);
  }

  double channel(int argb) => lum(argb & 0xFF);
  double other(int argb) => lum((argb >> 8) & 0xFF);
  double third(int argb) => lum((argb >> 16) & 0xFF);

  double rel(int argb) =>
      0.2126 * third(argb) + 0.7152 * other(argb) + 0.0722 * channel(argb);

  final la = rel(a), lb = rel(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('the chosen label clears the brand it sits on, in both themes', () {
    for (final p in [Palette.light, Palette.dark]) {
      final ratio = _contrast(p.onBrand.toARGB32(), p.brand.toARGB32());
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason:
            '${p.brightness.name}: the chosen label reads at '
            '${ratio.toStringAsFixed(2)}:1 on the brand',
      );
    }
  });

  test('no view hardcodes white on the brand', () {
    // The fix is the palette's own getter; a view that paints its own white is
    // the mistake this test exists to stop coming back.
    for (final f in Directory(
      'lib/influence',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final body = f.readAsStringSync();
      expect(
        body.contains('on ? Colors.white'),
        isFalse,
        reason: '${f.path} paints a chosen label white instead of onBrand',
      );
    }
  });
}
