import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/footing_engine.dart';

// The engine test proves the arithmetic of Eq [6-59]; this one proves the
// artefact. A band steel that is computed and never printed is a number nobody
// has, and a schedule listing one spacing for a footing whose middle strip
// needs two thirds of the steel will be built wrong.
//
// Note for whoever reads this next: every footing in sampleFootings() and
// hisFootings() comes out square, so the app's own sample data never exercises
// Eq [6-59] at all. The non-square case below is built here on purpose.

FootingsDesign _nonSquare() => bandFootings();

/// The schedule is read against the config that produced the design.
///
/// These tests used to hand it `const FootingsConfig(qAllow: 200)` - a config
/// with no grades - while the result came from a config that has them. That is
/// a pair the app never makes, and it crashed on the dowel's development
/// length. The design's own config is what a reader is looking at.
FootingsConfig _configOf(FootingsDesign d) => d.config;

void main() {
  test('a non-square footing prints the band as its own row', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    expect(
      f.bandShareB,
      lessThan(0.999),
      reason: 'the case must be non-square for this test to mean anything',
    );
    final schedule = footingElementSchedule(
      _configOf(_nonSquare()),
      f,
      nominalMaxAggMm: 20,
    );
    final b = schedule.rows.firstWhere((r) => r.mark.endsWith('-Bm'));
    expect(b.role, contains('central band'));
    expect(b.rule, contains('6-59'));
    expect(b.spacingMm, greaterThan(0));
    expect(b.count, greaterThan(0));
  });

  // The direction of the band, which is the thing a reader of the drawing
  // cannot check for himself: the strip carries MORE steel per metre than the
  // mesh, so its bars are CLOSER. The first cut of this feature divided a
  // per-metre steel by the strip's width and printed 490 mm spacing against a
  // uniform 185 - a band looser than the mesh it was meant to densify, which
  // is the clause read backwards.
  // Only the short side is banded. Banding both put a strip of the footing's
  // own length down its middle - a "band" as long as the footing, which is not
  // the clause and not something a fixer would build.
  test('only the short direction is banded', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    expect(f.sizeBM, lessThan(f.sizeLM));
    expect(f.hasBandB, isTrue);
    expect(f.hasBandL, isFalse);
    expect(f.bandShareL, 0);
  });

  // A redistribution, not an addition: the strip plus the two edges must be the
  // same number of bars as the uniform mesh. Drawing the edges at the uniform
  // pitch as well put 23 bars on a footing that needs 19.
  test('the band and the edges add up to the uniform count', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    expect(f.bandBarsB + f.bandEdgeBarsB, f.barsB);
    expect(f.bandEdgeSpacingBMm, greaterThan(f.spacingB));
  });

  // The strip's extent is what tells a band from a mistake. Banding the long
  // direction put a strip the length of the footing down its middle, and no
  // entity assertion noticed because nothing said how wide a band may be. At
  // A/B = 2 the band is exactly half the footing; more than half means the
  // wrong direction was banded.
  test('the band never spans the footing', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    expect(f.bandWidthBMm, lessThan(f.sizeLM * 1000));
    // NOT "less than half": the clause's width is the short side OR the column
    // plus the thickness, whichever is greater, and on FB2 the column governs
    // at 2700 against a 4300 long side - more than half. A band that reaches
    // the whole side is still the failure this guards.
    expect(f.bandWidthBMm, lessThanOrEqualTo(f.sizeLM * 1000 - 1e-9));
    // The band's width is the short side or the column's dimension along the
    // long side plus the thickness, whichever is greater.
    expect(
      f.bandWidthBMm,
      closeTo(math.max(f.sizeBM * 1000, f.columnHMm + f.thicknessMm), 1e-9),
    );
  });

  test('the band is tighter than the mesh, never looser', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    expect(f.bandSpacingBMm, lessThan(f.spacingB));
    // Per metre, not per millimetre: bandSteel is an area in mm2 and the width
    // is in mm, so the rate needs the width in metres.
    expect(f.bandSteelBMm2 / (f.bandWidthBMm / 1000), greaterThan(f.asB));
    // The ratio is the clause's, not a constant: at A/B = 2 with the short side
    // governing it is 4/3, and on a wider band it is larger. What must hold on
    // every footing is that the strip is denser than the mesh.
    expect(
      (f.bandSteelBMm2 / (f.bandWidthBMm / 1000)) / f.asB,
      greaterThan(1.0),
    );
  });

  test('the band share printed is the clause factor 2B\'/(A+B\')', () {
    final f = _nonSquare().results.firstWhere((r) => r.hasBandB);
    final long = f.sizeLM * 1000;
    final band = f.bandWidthBMm;
    expect(f.bandShareB, closeTo(2 * band / (long + band), 1e-9));
  });

  // The band's width is not the footing's short side. cl 6-7-2-2-5 takes the
  // short side OR the column's dimension along the long side plus the footing's
  // thickness, whichever is greater, and the share follows from that. The 67%
  // at A/B = 2 is what the formula gives when the short side governs, not a
  // constant to print.
  test('a large column widens the band and moves the share', () {
    // The sample's own config: the engine refuses a design without the grades,
    // the founding depth and the dead-to-live split, so a bare config here
    // produces no result at all and `results.first` throws.
    final design = FootingsDesign(bandFootingsConfig, [
      FootingInput(
        code: 'FB2',
        type: FootingType.interior,
        puKN: 2000,
        columnBMm: 900,
        columnHMm: 1800,
        mxKNm: 60,
        myKNm: 20,
      ),
    ]);
    final f = design.results.first;
    final shortSide = f.sizeBM * 1000;
    final columnPlusThickness = 1800 + f.thicknessMm;
    expect(
      columnPlusThickness,
      greaterThan(shortSide),
      reason:
          'the case must have the column governing for this test to mean '
          'anything: ${f.code} is ${f.sizeBM} x ${f.sizeLM} with t '
          '${f.thicknessMm}',
    );
    expect(f.bandWidthBMm, closeTo(columnPlusThickness, 1e-9));
    expect(
      f.bandShareB,
      closeTo(2 * f.bandWidthBMm / (f.sizeLM * 1000 + f.bandWidthBMm), 1e-9),
    );
    // The share is larger than the 67% the short side would give: the strip is
    // wider, so it carries more of the steel.
    expect(f.bandShareB, greaterThan(0.67));
  });

  // The drawing is an artefact too. A band in the schedule and not on the
  // sheet is half a clause, so this reads the DXF text the exporter writes.
  test('the DXF plan carries the band as bars and as a labelled line', () {
    final design = _nonSquare();
    final f = design.results.firstWhere((r) => r.hasBandB);
    final dxf = FootingDxf(
      footing: f,
      config: design.config,
      projectName: 'test',
    ).build().toDxf();
    expect(dxf, contains('Band B:'));
    expect(dxf, contains('cl 6-7-2-2-5'));
    expect(dxf, contains('Eq [6-59]'));
    // A citation has to be checkable: the clause, the equation and the page.
    expect(dxf, contains('p.6-70'));
    expect(dxf, isNot(contains('cl 6-59')));
    // The band's own spacing appears in the drawing, not only the uniform one.
    expect(dxf, contains('@ ${f.bandSpacingBMm.toStringAsFixed(0)}'));
    // And the strip is drawn: its outline is a rectangle on the hidden layer.
    expect(dxf, contains('HIDDEN'));
  });

  test('a square footing prints no band row, because nothing moves', () {
    final square = sampleFootings().results;
    expect(square, isNotEmpty);
    for (final f in square) {
      final s = footingElementSchedule(
        _configOf(sampleFootings()),
        f,
        nominalMaxAggMm: 20,
      );
      expect(
        s.rows.where((r) => r.mark.endsWith('m')),
        isEmpty,
        reason: '${f.code} is square: B = L = ${f.sizeBM}',
      );
    }
  });

  test('a config with no grades is refused by name, not crashed on', () {
    // The schedule reads the dowel's development length from f_cu and f_y. A
    // config without them used to throw `Null check operator used on a null
    // value`; it now returns the same refusal the engine gives, naming what is
    // missing. A guard nobody tests is the same defect wearing a coat.
    final f = bandFootings().results.first;
    final s = footingElementSchedule(
      const FootingsConfig(qAllow: 200),
      f,
      nominalMaxAggMm: 20,
    );
    expect(s.rows, isNotEmpty);
    expect(s.rows.single.cannotCount, contains('f_cu'));
    expect(s.rows.single.cannotCount, contains('f_y'));
    // And nothing was counted on the missing grades: no bar, no spacing.
    expect(s.rows.single.spacingMm, 0);
    expect(s.rows.single.count, 0);
  });
}
