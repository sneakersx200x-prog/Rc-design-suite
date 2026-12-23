// ignore_for_file: avoid_print
import 'package:astruct/layout_engine.dart';

void run(
  String name, {
  required double slope,
  required double live,
  double t = 140,
  double? column,
}) {
  final s = suggestColumnLayout(
    SiteInput(
      boundary: rectangleBoundary(12, 18),
      floors: 5,
      liveLoadKnm2: live,
      slabThicknessMm: t,
      fyMpa: 400,
      fcuMpa: 30,
      slopePercent: slope,
      slopeDirectionDeg: 0,
      columnSideM: column,
    ),
  );
  final kinds = <String, int>{};
  for (final c in s.columns) {
    kinds[c.kind] = (kinds[c.kind] ?? 0) + 1;
  }
  final interior = s.columns.where((c) => c.kind == 'interior').toList();
  print(
    '$name: ${s.columnCount} cols $kinds, bays ${s.baysU.length}x${s.baysV.length} '
    '${s.baysU.first.toStringAsFixed(2)}x${s.baysV.first.toStringAsFixed(2)}, maxBay ${s.longestBayM.toStringAsFixed(2)}, '
    'slabNeeded ${s.worstThicknessRequiredMm.toStringAsFixed(0)}, limit ${s.minSpacingM.toStringAsFixed(2)}, '
    'closest ${s.closestPairM.toStringAsFixed(2)}, drop ${s.levelDropM.toStringAsFixed(2)}, '
    'interior load ${interior.isEmpty ? "-" : interior.first.liveLoadKN.toStringAsFixed(0)} kN, '
    'warnings ${s.warnings.length}',
  );
}

void main() {
  run('slope 1%, LL 2', slope: 1, live: 2);
  run('slope 3%, LL 5', slope: 3, live: 5);
  run('slope 3%, LL 5, t 160', slope: 3, live: 5, t: 160);
  run('slope 3%, LL 5, column 700', slope: 3, live: 5, column: 0.70);
}
