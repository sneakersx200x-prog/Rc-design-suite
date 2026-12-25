// One layer of steel, as a drawing needs it: how many bars, how thick, the call
// that names them, and the dots that draw them.
//
// The call and the dots are read from the same object. A section cannot print
// seven bars and draw four: it draws `count` dots and its call says `count`, or
// it draws nothing and the call is a dash. A drawing with no data for a layer
// passes null and the call is a dash - never a default that looks like a
// decision.

import 'package:material_ui/material_ui.dart';

class BarLayer {
  const BarLayer({this.count, this.diaMm});

  final int? count;
  final double? diaMm;

  bool get known => count != null && count! > 0 && diaMm != null && diaMm! > 0;

  /// 3T16, or a dash when the design has not given this layer.
  String get call => known ? '${count}T${mmText(diaMm!)}' : '—';

  /// The same call with the spacing after it: 12T16@150.
  String callAt(double? spacingMm) => !known
      ? '—'
      : '$call${spacingMm != null && spacingMm > 0 ? '@${mmText(spacingMm)}' : ''}';

  /// The dots this layer is drawn with, inside the link.
  List<Offset> dotsIn(Rect inner, {required bool atTop}) {
    if (!known) return const [];
    final n = count!;
    final y = atTop ? inner.top + 5 : inner.bottom - 5;
    final left = inner.left + 5, right = inner.right - 5;
    if (n == 1) return [Offset((left + right) / 2, y)];
    return [
      for (var i = 0; i < n; i++)
        Offset(left + (right - left) * i / (n - 1), y),
    ];
  }

  /// Bars at a real spacing across a width, for a layer drawn as a mesh rather
  /// than as a row of counted bars: the count comes out of the width and the
  /// spacing the engine gave, so the drawing cannot invent one.
  List<Offset> spacedIn(
    Rect line, {
    required double spacingMm,
    required double widthMm,
  }) {
    if (!known || spacingMm <= 0 || widthMm <= 0) return const [];
    final n = (widthMm / spacingMm).floor() + 1;
    if (n <= 0) return const [];
    return [
      for (var i = 0; i < n; i++)
        Offset(line.left + line.width * (i / (n - 1)), line.center.dy),
    ];
  }
}

/// A millimetre value as a drawing prints it: 250, or 12.5 when it is not whole.
String mmText(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
