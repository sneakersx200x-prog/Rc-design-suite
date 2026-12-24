// Two paths, one verdict.
//
// The layout engine (panelThickness / deflectionWaiver) and the slab design
// engine (slabMinThickness) both answer "is this slab thick enough". They were
// answering differently: the layout path measured every panel against [35, 40,
// 45] and the design path chose between [30, 35, 40] and [35, 40, 45], and the
// layout path carried Table 4-10's deflection waiver while the design path had
// never heard of it. Same slab, two answers, depending on which screen asked.
//
// These tests hold the two paths together on the numbers each returns.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/layout_engine.dart';
import 'package:astruct/slab_engine.dart';

void main() {
  for (final c in [0, 1, 2]) {
    test('a one-way panel, continuity $c: both paths require the same mm', () {
      final layout = panelThickness(
        shortSpanM: 4,
        longSpanM: 9, // ratio 2.25: one-way
        fyMpa: 400,
        shortContinuity: c,
        longContinuity: c,
      );
      final engine = slabMinThickness(spanMm: 4000, continuity: c);
      expect(engine.requiredMm, closeTo(layout.requiredMm, 1e-6));
      expect(engine.divisor, closeTo(4000 / layout.ratioMm, 1e-9));
    });
  }

  test('a one-way slab that earns the waiver earns it from both paths', () {
    // 4 m simply supported at fy 400: Table 4-10's 25 is divided by Eq [4-81]
    // (0.40 + 400/700 = 0.9714), so the waiver needs 4000 / 25.735 = 155.4 mm.
    final w = deflectionWaiver(shortSpanM: 4, fyMpa: 400, shortContinuity: 0);
    final r = designOneWayPanel(
      spanM: 4,
      otherSpanM: 9,
      wu: 12.85,
      fcu: 30,
      fy: 400,
      thickness: 160,
      cover: 20,
      barDiameter: 10,
      continuity: 0,
    );
    expect(w.applies, isTrue);
    expect(w.requiredMm, closeTo(4000 / (25 / (0.40 + 400 / 700)), 1e-6));
    expect(
      r.waiverRequiredMm,
      closeTo(w.requiredMm, 1e-6),
      reason:
          'the design engine has to read the same waiver the layout '
          'engine reads, or one screen waives a calculation the other does '
          'not',
    );
    expect(
      r.waiverApplies,
      isTrue,
      reason: '160 mm is over the 155.4 the table needs at fy 400',
    );
    expect(r.thicknessVerdict, contains('Table 4-10'));
  });

  test(
    'a slab under the waiver thickness does not earn it from either path',
    () {
      final w = deflectionWaiver(shortSpanM: 4, fyMpa: 400, shortContinuity: 0);
      final r = designOneWayPanel(
        spanM: 4,
        otherSpanM: 9,
        wu: 12.85,
        fcu: 30,
        fy: 400,
        thickness: 140,
        cover: 20,
        barDiameter: 10,
        continuity: 0,
      );
      expect(140, lessThan(w.requiredMm));
      expect(r.waiverApplies, isFalse);
      expect(r.thicknessVerdict, contains('not waived'));
    },
  );
}
