// "Which one is nearer" is a question about the list, not about the reader's
// patience. These tests hold the answer: the nearest change is the first row,
// and it is the one that spends the least of its own material.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_interaction.dart';

ColumnSectionInput _section({double b = 400, double h = 400, int bars = 8}) {
  final ring = ringLayout(bars, bMm: b, hMm: h);
  return ColumnSectionInput(
    depthMm: b,
    widthMm: h,
    dPrimeMm: 41,
    faceBars: ring.$1,
    sideBars: ring.$2,
    barDiaMm: 16,
    fcu: 30,
    fy: 400,
  );
}

void main() {
  test('a point outside gets options, and every one carries a cost', () {
    final s = _section();
    final curve = ColumnInteractionCurve.of(s);
    final demand = curve.momentCapacityAt(800) * 1.15;
    final options = optionsToFit(
      section: s,
      mKNm: demand,
      nKN: 800,
      maxDimMm: 1000,
      barDiaMm: 16,
      maxSteelPct: 4,
    );
    expect(options, isNotEmpty);
    for (final o in options) {
      expect(o.cost.isFinite, isTrue);
      // A cost is a fraction of what the section already had, so it is either
      // more of the same material or nothing at all - never less.
      expect(o.cost, greaterThanOrEqualTo(-1e-9));
    }
    // Both kinds are searched, so the two answers the brief asks for exist.
    expect(options.map((o) => o.kind).toSet().length, 2);
  });

  test('the ranked list puts a working change first, cheapest of them', () {
    final s = _section();
    final curve = ColumnInteractionCurve.of(s);
    final options = optionsToFit(
      section: s,
      mKNm: curve.momentCapacityAt(800) * 1.15,
      nKN: 800,
      maxDimMm: 1000,
      barDiaMm: 16,
      maxSteelPct: 4,
    );
    final ranked = rankOptions(options);
    expect(
      ranked.first.works,
      isTrue,
      reason: 'the first row has to be an answer',
    );
    final working = options.where((o) => o.works).toList()
      ..sort((a, b) => a.cost.compareTo(b.cost));
    expect(ranked.first.cost, closeTo(working.first.cost, 1e-12));
    expect(ranked.first.kind, working.first.kind);
    // Nothing that fails is placed above something that works.
    var seenFailure = false;
    for (final o in ranked) {
      if (!o.works) seenFailure = true;
      if (seenFailure) expect(o.works, isFalse);
    }
  });

  test('the cheapest working change is the nearer one by its own material', () {
    final s = _section();
    final options = optionsToFit(
      section: s,
      mKNm: ColumnInteractionCurve.of(s).momentCapacityAt(800) * 1.15,
      nKN: 800,
      maxDimMm: 1000,
      barDiaMm: 16,
      maxSteelPct: 4,
    );
    final working = options.where((o) => o.works).toList();
    if (working.length < 2) return; // one answer is still an answer
    final best = rankOptions(options).first;
    for (final o in working) {
      expect(best.cost, lessThanOrEqualTo(o.cost + 1e-12));
    }
  });
}
