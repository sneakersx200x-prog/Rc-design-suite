// Prints the suggested layout for a set of sample plots, as JSON, so the numbers
// and the drawing can be reviewed outside the app.
//
//   dart run tool/layout_dump.dart > /tmp/layout.json

// A review tool: printing is what it does.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:math' as math;

import 'package:astruct/layout_engine.dart';

SiteInput _input(List<SitePoint> boundary, {required double t, int floors = 5, double live = 2.0, double? minBay, String use = 'residential'}) =>
    SiteInput(
      boundary: boundary,
      floors: floors,
      liveLoadKnm2: live,
      slabThicknessMm: t,
      fyMpa: 400,
      fcuMpa: 30,
      minBayM: minBay,
      use: use,
    );

void main() {
  final cases = <String, SiteInput>{
    'rect_20x15_t140': _input(rectangleBoundary(20, 15), t: 140),
    'rect_30x12_t160': _input(rectangleBoundary(30, 12), t: 160),
    'rect_26x9_t140': _input(rectangleBoundary(26, 9), t: 140, floors: 6),
    'small_8x7_t120': _input(rectangleBoundary(8, 7), t: 120, floors: 3),
    'L_20x15_notch6x5_t150': _input(lBoundary(20, 15, 6, 5), t: 150, floors: 4, live: 3.0),
    'tri_24x14_t130': _input(triangleBoundary(24, 14, 10), t: 130, floors: 3),
    'rot_18_sq_30deg_t140': _input(_rotatedSquare(18, 30), t: 140),
    'big_40x30_t180': _input(rectangleBoundary(40, 30), t: 180, floors: 8),
    'sloped_20x15_t140': SiteInput(
      boundary: rectangleBoundary(20, 15),
      floors: 5,
      liveLoadKnm2: 2.0,
      slabThicknessMm: 140,
      fyMpa: 400,
      fcuMpa: 30,
      slopePercent: 3.0,
      slopeDirectionDeg: 0,
    ),
  };

  final out = <String, dynamic>{};
  for (final entry in cases.entries) {
    final input = entry.value;
    final problems = input.problems();
    if (problems.isNotEmpty) {
      out[entry.key] = {'problems': problems};
      continue;
    }
    final s = suggestColumnLayout(input);
    out[entry.key] = {
      'areaM2': s.areaM2,
      'floors': input.floors,
      'liveLoadKnm2': input.liveLoadKnm2,
      'slabThicknessMm': input.slabThicknessMm,
      'columnCount': s.columnCount,
      'maxShortSpanM': s.maxShortSpanM,
      'governingBetaP': s.governingBetaP,
      'worstThicknessRequiredMm': s.worstThicknessRequiredMm,
      'levelDropM': s.levelDropM,
      'minSpacingM': s.minSpacingM,
      'closestPairM': s.closestPairM,
      'closestPair': s.closestPair,
      'combinedFootingPairs': [
        for (final p in s.combinedFootingPairs) {'a': p.a, 'b': p.b, 'distanceM': p.distanceM}
      ],
      'mergedCandidates': s.mergedCandidates,
      'angleDeg': s.angleDeg,
      'originU': s.originU,
      'originV': s.originV,
      'axisU': [s.axisU.x, s.axisU.y],
      'axisV': [s.axisV.x, s.axisV.y],
      'baysU': s.baysU,
      'baysV': s.baysV,
      'columns': [for (final c in s.columns) c.toJson()],
      'panels': [for (final p in s.panels) p.toJson()],
      'boundary': [
        for (final p in s.boundary) [p.x, p.y]
      ],
      'reasons': [
        for (final r in s.reasons) {'text': r.text, 'source': r.source}
      ],
      'warnings': [
        for (final w in s.warnings) {'text': w.text, 'severe': w.severe}
      ],
    };
    final s2 = s;
    print('${entry.key}: ${s2.columnCount} columns, bays ${s2.baysU.length}x${s2.baysV.length}, '
        'bay ${s2.baysU.isEmpty ? '-' : s2.baysU.first.toStringAsFixed(2)} x '
        '${s2.baysV.isEmpty ? '-' : s2.baysV.first.toStringAsFixed(2)}, '
        'max short ${s2.maxShortSpanM.toStringAsFixed(2)}, worst slab ${s2.worstThicknessRequiredMm.toStringAsFixed(0)} mm, '
        'warnings ${s2.warnings.length}, closest pair ${s2.closestPairM.toStringAsFixed(2)} m, '
        'combined pairs ${s2.combinedFootingPairs.length}');
  }
  print('JSON:');
  print(const JsonEncoder.withIndent(' ').convert(out));
}

List<SitePoint> _rotatedSquare(double side, double deg) {
  final a = deg * math.pi / 180;
  return [
    for (final p in rectangleBoundary(side, side))
      SitePoint(
        (p.x - side / 2) * math.cos(a) - (p.y - side / 2) * math.sin(a) + side / 2,
        (p.x - side / 2) * math.sin(a) + (p.y - side / 2) * math.cos(a) + side / 2,
      ),
  ];
}
