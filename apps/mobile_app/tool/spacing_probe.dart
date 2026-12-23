// ignore_for_file: avoid_print
import 'package:astruct/layout_engine.dart';

void main() {
  final cases = {
    'rect 20x15': rectangleBoundary(20, 15),
    'L 20x15 notch 6x5': lBoundary(20, 15, 6, 5),
    'triangle 24x14': triangleBoundary(24, 14, 10),
    'custom pentagon': const [
      SitePoint(0, 0), SitePoint(18, 0), SitePoint(22, 8), SitePoint(11, 13), SitePoint(0, 9),
    ],
    'small 8x7': rectangleBoundary(8, 7),
  };
  print('min spacing rule: ${minColumnSpacingM.toStringAsFixed(2)} m');
  for (final e in cases.entries) {
    final s = suggestColumnLayout(SiteInput(
        boundary: e.value, floors: 5, liveLoadKnm2: 2, slabThicknessMm: 140, fyMpa: 400, fcuMpa: 30));
    print('${e.key}: ${s.columnCount} cols, closest ${s.closestPairM.toStringAsFixed(2)} m (${s.closestPair}), '
        'merged ${s.mergedCandidates}, severe ${s.hasSevereWarning}');
    for (final t in s.trials) {
      print('    ${t.angleDeg.toStringAsFixed(1)}° -> ${t.columns} cols');
    }
  }
}
