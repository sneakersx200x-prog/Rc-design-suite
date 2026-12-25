// Torsion reaches the beam, from the project to the printed line.
//
// The engine could always design torsion: `designTorsion` returns the stirrup
// area, the longitudinal steel and the spacing, and `designBeam` takes the
// closer of the shear and torsion spacings. Nothing ever passed it a torque.
// `BeamLineScreen` held `torsionKNm = 0`, both real call sites built it with
// `(line:, model:)`, and `designBeamLineWithLoads` had no torsion parameter at
// all - so every beam in the app was designed for T = 0, and a beam that needs
// no torsion steel looks exactly like a beam that was never asked.
//
// Three states, and the test pins all three: no input (not a zero), a torque
// with no type (a REVIEW, never a guessed type), and a torque with a type
// (designed, and the spacing is the closer of shear and torsion).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/torsion_engine.dart';
import 'package:astruct/torsion_input.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    // The project carries the two grades: a beam design reads f_cu and f_y off
    // the project and nowhere else, and a project without them refuses rather
    // than designing on the app's own - which is what the screen's INVALID
    // INPUT says, and what this test was reading instead of its own subject.
    final p = Project(name: 'torsion input', modules: {});
    p.setValue('slab', 'fcu', 30);
    p.setValue('slab', 'fy', 420);
    AppState.instance.project = p;
  });
  tearDown(() => AppState.instance.project = null);

  Future<void> pump(WidgetTester tester, BuildingModel m) async {
    tester.view.physicalSize = const Size(360 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        BeamLineScreen(line: m.beamLines.first, model: m),
        brightness: Brightness.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  String screenText(WidgetTester t) =>
      t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').join('\n');

  testWidgets('no entry is an empty input, printed as one, not as a zero', (
    t,
  ) async {
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    final line = m.beamLines.first;
    expect(readBeamTorsion(AppState.instance.project, line.name), isNull);

    final d = designBeamLineWithLoads(
      m,
      line,
      columnWidthM: m.columnSideM,
      fcu: 30,
      fy: 420,
    )!;
    final shearOnly = d.design.stirrupSpacingMm;
    expect(shearOnly, greaterThan(0));

    await pump(t, m);
    final body = screenText(t);
    expect(body, contains('no torsion entered for this line'));
    expect(body, contains('not a design for T = 0'));
  });

  testWidgets(
    'a torque with no type is a REVIEW, and the type is not guessed',
    (t) async {
      final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
      final line = m.beamLines.first;
      writeBeamTorsion(
        AppState.instance.project!,
        line.name,
        const BeamTorsionInput(tKNm: 40),
      );
      final stored = readBeamTorsion(AppState.instance.project, line.name)!;
      expect(stored.type, isNull);
      expect(stored.needsType, isTrue);
      expect(stored.source, TorsionInputSource.manual);

      // The engine is asked and refuses: every candidate section is skipped,
      // because a torque with no type cannot be designed. The line's own review
      // sentence is what the screen prints.
      final d = designBeamLineWithLoads(
        m,
        fcu: 30,
        fy: 420,
        line,
        columnWidthM: m.columnSideM,
        torsionKnm: stored.tKNm,
        torsionType: stored.type,
      );
      expect(
        torsionReviewLine(torsionKnm: stored.tKNm, torsion: null),
        isNotNull,
        reason: 'no steel, so the row carries the refusal',
      );
      expect(
        d?.design.stirrupSpacingMm ?? 0,
        anyOf(0, lessThanOrEqualTo(0)),
        reason: 'a refusal is not a spacing',
      );

      await pump(t, m);
      final body = screenText(t);
      expect(body, contains('torsion type not named'));
      expect(body, contains('REVIEW'));
    },
  );

  testWidgets('a torque with a type designs, and the spacing is the closer of '
      'shear and torsion', (t) async {
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    final line = m.beamLines.first;
    final shearOnly = designBeamLineWithLoads(
      m,
      line,
      columnWidthM: m.columnSideM,
      fcu: 30,
      fy: 420,
    )!.design.stirrupSpacingMm;

    writeBeamTorsion(
      AppState.instance.project!,
      line.name,
      const BeamTorsionInput(tKNm: 40, type: TorsionType.compatibility),
    );
    final stored = readBeamTorsion(AppState.instance.project, line.name)!;
    expect(stored.type, TorsionType.compatibility);

    final d = designBeamLineWithLoads(
      m,
      fcu: 30,
      fy: 420,
      line,
      columnWidthM: m.columnSideM,
      torsionKnm: stored.tKNm,
      torsionType: stored.type,
    )!;
    final spacing = d.design.stirrupSpacingMm;
    expect(
      spacing,
      greaterThan(0),
      reason: '40 kN.m at this section is designable',
    );
    expect(
      spacing,
      lessThan(shearOnly),
      reason: 'the torsion spacing can only tighten the shear spacing',
    );

    await pump(t, m);
    final body = screenText(t);
    expect(body, contains('T = 40.00 kN.m'));
    expect(body, contains('compatibility'));
    expect(body, contains('typed here'));
  });

  test('the schedule prints the two torsion marks, and none without a torque', () {
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    final line = m.beamLines.first;
    final d = designBeamLineWithLoads(
      m,
      line,
      columnWidthM: m.columnSideM,
      fcu: 30,
      fy: 420,
    )!;

    final without = beamElementSchedules(
      m,
      line,
      d,
      nominalMaxAggMm: 20,
    ).expand((e) => e.rows).map((r) => r.mark).toList();
    expect(
      without.where((x) => x.endsWith('-S2') || x.endsWith('-T2')),
      isEmpty,
      reason: 'no torque, no torsion detail',
    );

    // A torque this section can carry. T = 40 on 250 x 500 is a refusal, not a
    // design: 4.324 N/mm2 of combined stress against the 3.130 of Eq. [4-58],
    // and the engine says so rather than printing bars. The point here is the
    // schedule, so the first torque the section takes is the one used.
    TorsionDesign? t;
    for (final tk in [8.0, 10.0, 12.0, 15.0, 20.0]) {
      final candidate = torsionForLine(
        lineDesign: d,
        line: line,
        input: BeamTorsionInput(tKNm: tk, type: TorsionType.compatibility),
      );
      if (candidate?.steel != null) {
        t = candidate;
        break;
      }
    }
    expect(
      t?.steel,
      isNotNull,
      reason: 'the section carries some torque, or this test proves nothing',
    );
    final withT = beamElementSchedules(
      m,
      line,
      d,
      torsion: t,
      nominalMaxAggMm: 20,
    ).expand((e) => e.rows).map((r) => r.mark).toList();
    expect(
      withT.where((x) => x.endsWith('-S2')).length,
      greaterThan(0),
      reason: 'the closed stirrup is a schedule row',
    );
    expect(
      withT.where((x) => x.endsWith('-T2')).length,
      greaterThan(0),
      reason: 'the longitudinal torsion bars are a schedule row',
    );
  });
}
