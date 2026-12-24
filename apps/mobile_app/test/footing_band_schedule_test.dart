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

FootingsDesign _nonSquare() => FootingsDesign(
      const FootingsConfig(qAllow: 200),
      [
        FootingInput(
          code: 'F1',
          type: FootingType.interior,
          puKN: 1200,
          // the size ratio follows the column: a 300x600 column makes a
          // footing twice as long as it is wide, which is the case Eq [6-59]
          // is about.
          columnBMm: 300,
          columnHMm: 600,
          mxKNm: 60,
          myKNm: 20,
        ),
      ],
    );

void main() {
  test('a non-square footing prints the band as its own row', () {
    final f = _nonSquare().results.first;
    expect(f.bandShareB, lessThan(0.999),
        reason: 'the case must be non-square for this test to mean anything');
    final schedule = footingElementSchedule(const FootingsConfig(qAllow: 200), f);
    final b = schedule.rows.firstWhere((r) => r.mark.endsWith('-Bm'));
    expect(b.role, contains('central band'));
    expect(b.rule, contains('6-59'));
    expect(b.spacingMm, greaterThan(0));
    expect(b.count, greaterThan(0));
  });

  test('the band share printed is the clause factor 2B/(A+B)', () {
    final f = _nonSquare().results.first;
    final long = f.sizeLM > f.sizeBM ? f.sizeLM : f.sizeBM;
    final short = f.sizeLM > f.sizeBM ? f.sizeBM : f.sizeLM;
    expect(f.bandShareB, closeTo(2 * short / (long + short), 1e-9));
  });

  // The drawing is an artefact too. A band in the schedule and not on the
  // sheet is half a clause, so this reads the DXF text the exporter writes.
  test('the DXF plan carries the band as bars and as a labelled line', () {
    final design = _nonSquare();
    final f = design.results.first;
    final dxf = FootingDxf(
      footing: f,
      config: design.config,
      projectName: 'test',
    ).build().toDxf();
    expect(dxf, contains('Band B:'));
    expect(dxf, contains('cl 6-59'));
    // The band's own spacing appears in the drawing, not only the uniform one.
    expect(dxf, contains('@ ${f.bandSpacingBMm.toStringAsFixed(0)}'));
    // And the strip is drawn: its outline is a rectangle on the hidden layer.
    expect(dxf, contains('HIDDEN'));
  });

  test('a square footing prints no band row, because nothing moves', () {
    final square = sampleFootings().results;
    expect(square, isNotEmpty);
    for (final f in square) {
      final s = footingElementSchedule(const FootingsConfig(qAllow: 200), f);
      expect(s.rows.where((r) => r.mark.endsWith('m')), isEmpty,
          reason: '${f.code} is square: B = L = ${f.sizeBM}');
    }
  });
}
