// A number a beam row prints is the design's, not the app's.
//
// The audit's rule: a value the project does not hold is a refusal, and a value
// it does hold is the one every page prints. These two were the last places a
// beam's page carried a number that belonged to nobody's project - the bond
// length computed at 30/400 whatever the design was made of, and the cover at
// the engine's own 25 while the cover card said something else. Both tests fail
// on the code before the fix.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/development_length.dart';

import 'fixtures/his_project.dart';
import 'schedule_materials_fixture.dart';

/// The bidi isolate marks the interface puts round a number, which make a
/// plain `contains('25 mm cover')` miss a sentence that says exactly that.
String plain(String s) => s.replaceAll('\u2068', '').replaceAll('\u2069', '');

/// The first line's schedule at a pair of grades and a beam cover.
({List<BarScheduleRow> rows, List<String> notes, BeamLineDesign design})
beamAt({required double fcu, required double fy, double? coverMm}) {
  projectWithMaterials(fcu: fcu, fy: fy);
  if (coverMm != null) {
    AppState.instance.project!.setValue('cover', 'beam', coverMm);
  }
  final model = hisProject().model;
  final line = model.beamLines.first;
  final design = designBeamLineWithLoads(model, line);
  expect(design, isNotNull, reason: 'the line has no design to schedule');
  final elements = beamElementSchedules(
    model,
    line,
    design!,
    nominalMaxAggMm: 20,
  );
  return (
    rows: [for (final e in elements) ...e.rows],
    notes: [for (final e in elements) ...e.notes],
    design: design,
  );
}

double? statedBondMm(String rule) {
  final m = RegExp(r'= (\d+) mm past the critical section').firstMatch(rule);
  return m == null ? null : double.parse(m.group(1)!);
}

void main() {
  test('the bond length a beam row prints is the design\'s grades', () {
    // L_d goes with f_y and against sqrt(f_cu). The row computed it at 400 and
    // 30 whatever the design was made of, so a C40/500 line printed the length
    // a C30/400 line needs, beside a bar chosen for another concrete.
    final at = beamAt(fcu: 40, fy: 500);
    final bottom = at.rows.firstWhere((r) => r.mark.endsWith('-B1'));
    final stated = statedBondMm(bottom.rule);
    expect(stated, isNotNull, reason: 'the bottom row states a bond length');
    final d = at.design.design.dBottomMm;
    final own =
        developmentLengthMm(
          phiMm: bottom.diameterMm,
          fy: at.design.inputs.fy,
          fcu: at.design.inputs.fcu,
          surface: BarSurface.deformed,
        ) +
        0.3 * d;
    final atAppGrades =
        developmentLengthMm(
          phiMm: bottom.diameterMm,
          fy: 400,
          fcu: 30,
          surface: BarSurface.deformed,
        ) +
        0.3 * d;
    // The row prints the length its own grades give...
    expect(stated, closeTo(own, 1.0));
    // ...and that is not the number the app's old 30/400 gave.
    expect((own - atAppGrades).abs(), greaterThan(1.0));
    expect(stated, isNot(closeTo(atAppGrades, 1.0)));
  });

  test('the cover a beam row is laid out in is the cover card\'s', () {
    // The card's beam field, which the fire line already read. The schedule
    // carried its own 25, so a project on 30 had its bars laid out in a web
    // 5 mm wider than the design measured and its links cut for a cover the
    // drawing does not show.
    final at25 = beamAt(fcu: 30, fy: 400, coverMm: 25).notes.join(' ');
    final at40 = beamAt(fcu: 30, fy: 400, coverMm: 40).notes.join(' ');
    expect(plain(at25), contains('25 mm cover'));
    expect(plain(at40), contains('40 mm cover'));
  });
}
