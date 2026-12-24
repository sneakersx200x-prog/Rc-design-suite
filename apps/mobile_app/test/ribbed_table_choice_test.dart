import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// Which table the panel is distributed with, who picks it, and what the choice
// is worth in steel on one panel.
void main() {
  RibbedPanelDesign panel({required bool flangeComplete}) => ribbedPanelDesign(
    dimensions: const RibbedDimensions(
      kind: RibbedKind.ribbed,
      ribSpacingMm: 500,
      ribWidthMm: 120,
      toppingMm: 70,
      depthMm: 300,
    ),
    shortSpanM: 5,
    longSpanM: 7,
    wuKnm2: 12.85,
    liveLoadKnm2: 3,
    flangeComplete: flangeComplete,
    toppingMm: 70,
    coverMm: 25,
    barMm: 12,
    fcu: 30,
    fy: 400,
    oneWay: false,
  );

  test('the flange decides the table, and the screen shows which', () {
    final complete = panel(flangeComplete: true);
    final incomplete = panel(flangeComplete: false);
    expect(complete.moments!.basis, 'Table 6-2-a, p.6-9');
    expect(incomplete.moments!.basis, 'Table 6-2-b, p.6-15');
    expect(complete.moments!.sum, lessThan(1.0));
    expect(incomplete.moments!.sum, closeTo(1.0, 1e-9));
  });

  test('the choice is worth this much steel on one panel', () {
    final complete = panel(flangeComplete: true);
    final incomplete = panel(flangeComplete: false);
    final ribRatio =
        incomplete.rib!.asRequiredMm2 / complete.rib!.asRequiredMm2;
    // ignore: avoid_print
    print(
      'RIBSWING complete=${complete.rib!.asRequiredMm2.toStringAsFixed(0)} '
      'incomplete=${incomplete.rib!.asRequiredMm2.toStringAsFixed(0)} '
      'ratio=${ribRatio.toStringAsFixed(3)} '
      'MshortComplete=${complete.moments!.mShortKNmPerM.toStringAsFixed(1)} '
      'MshortIncomplete=${incomplete.moments!.mShortKNmPerM.toStringAsFixed(1)}',
    );
    expect(ribRatio, greaterThan(1.0));
  });

  test('the citation is the ribbed clause, not the solid slab one', () {
    // 6-2-1 is the solid slab clause. A ribbed panel is 6-2-2-3, and citing
    // 6-2-1-5-2 on the screen sends the reader to a clause about another
    // element.
    final light = ribbedTwoWayBranch(liveLoadKnm2: 3, flangeComplete: true);
    final heavy = ribbedTwoWayBranch(liveLoadKnm2: 6, flangeComplete: true);
    final incomplete = ribbedTwoWayBranch(
      liveLoadKnm2: 3,
      flangeComplete: false,
    );
    // Changed on 24 Dec 2026: the page prints no sub-item number for either
    // case. 6-2-2-3's item «ب» lists two cases as plain numbers 1 and 2, so the
    // clause is quoted and the case is described in words.
    expect(light.clause, contains('6-2-2-3'));
    expect(light.clause, contains('(ب)(1)'));
    expect(heavy.clause, contains('(ب)(1)'));
    expect(incomplete.clause, contains('(ب)(2)'));
    expect(light.caseInWords, contains('full compression flange'));
    expect(incomplete.caseInWords, contains('incomplete compression flange'));
    for (final b in [light, heavy, incomplete]) {
      expect(b.clause.contains('6-2-1'), isFalse);
    }
  });
}
