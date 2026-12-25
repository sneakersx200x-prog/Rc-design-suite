// A value the project does not hold is a refusal, not a default.
//
// The audit at e567e1bf found the engines designing on numbers that belonged to
// nobody's project: 250 kPa of bearing pressure from a preliminary table, 30 and
// 400 MPa of grade from one building, 1.44496908375492 from one division, and a
// stair on 25 MPa while the beams of the same bar schedule were on the project's
// grade. Every test here fails on the code before the fix and passes after it.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

/// One footing under a load heavy enough that bending, not the minimum steel,
/// decides its bars: the grade is then what the steel is proportional to.
FootingInput heavyFooting() => FootingInput(
  code: 'F1',
  type: FootingType.interior,
  puKN: 8000,
  columnBMm: 400,
  columnHMm: 400,
  mxKNm: 0,
  myKNm: 0,
  dowelCount: 8,
);

FootingsConfig configAt({
  double? qAllow = 250,
  double? fcu = 30,
  double? fy = 400,
  double? serviceRatio = 1.4,
}) => FootingsConfig(
  qAllow: qAllow,
  foundingDepth: 1.5,
  fcu: fcu,
  fy: fy,
  serviceRatio: serviceRatio,
);

void main() {
  setUp(FootingsProject.resetShared);

  group('D7 · the bearing pressure is the soil report, never a table', () {
    test('the schedule config holds no pressure of its own', () {
      // The schedule used to build `FootingsConfig(qAllow: 250)` at the call
      // site, which is how it got past the engine's own refusal.
      expect(FootingsProject.shared.config.qAllow, isNull);
      final design = FootingsDesign(FootingsProject.shared.config, [
        heavyFooting(),
      ]);
      expect(design.results, isEmpty);
      // What the refusal has to say is that the pressure is the soil report's
      // and that no indicative table stands in for it. It used to name table
      // 3-16 here, and the sentence stopped naming it when the 250 kPa default
      // it came from was taken out of the app: naming a table beside a refusal
      // invites reading a number out of it. The guard is the two claims, not
      // the table's number.
      expect(design.refusal, contains('soil report'));
      expect(design.refusal, contains('no indicative table'));
    });

    test(
      'a schedule with no soil report prints no pad and names the input',
      () {
        // Built from l10n in the interface language: Arabic is set before the
        // sentence is read, then the same refusal is read in English.
        AppState.instance.setLanguage('ar');
        final schedule = footingsRefusedSchedule(configAt(qAllow: null));
        expect(schedule.rows, hasLength(1));
        expect(schedule.rows.single.cannotCount, contains('قدرة التحمّل'));
        expect(schedule.rows.single.cannotCount, contains('مش مدخلة'));
        AppState.instance.setLanguage('en');
        final english = footingsRefusedSchedule(configAt(qAllow: null));
        expect(english.rows.single.cannotCount, contains('Not entered:'));
        expect(english.rows.single.cannotCount, contains('قدرة التحمّل'));
        AppState.instance.setLanguage('en');
      },
    );

    test('a 150 kPa report gives a pad at least 40 % larger than 250 did', () {
      final at250 = FootingsDesign(configAt(qAllow: 250), [heavyFooting()]);
      final at150 = FootingsDesign(configAt(qAllow: 150), [heavyFooting()]);
      final a250 = at250.results.single.sizeBM * at250.results.single.sizeLM;
      final a150 = at150.results.single.sizeBM * at150.results.single.sizeLM;
      expect(a150 / a250, greaterThan(1.40));
    });
  });

  group('D6 · the grades are the project\'s', () {
    test('no grade means no design', () {
      final noFcu = FootingsDesign(configAt(fcu: null), [heavyFooting()]);
      expect(noFcu.results, isEmpty);
      expect(noFcu.refusal, contains('f_cu'));

      final noFy = FootingsDesign(configAt(fy: null), [heavyFooting()]);
      expect(noFy.results, isEmpty);
      expect(noFy.refusal, contains('f_y'));
    });

    test('a 500-grade footing gets the steel its grade implies', () {
      final at400 = FootingsDesign(configAt(fy: 400), [heavyFooting()]);
      final at500 = FootingsDesign(configAt(fy: 500), [heavyFooting()]);
      final r400 = at400.results.single;
      final r500 = at500.results.single;
      // As ∝ 1/fy on a section in bending, and this section is in bending:
      // the minimum steel is not what decided either bar.
      expect(r400.asB, greaterThan(r400.asMinTotalMm2));
      expect(r500.asB / r400.asB, closeTo(400 / 500, 0.03));
    });

    test('a 40 MPa footing is not designed as a 30 MPa one', () {
      final at30 = FootingsDesign(configAt(fcu: 30), [heavyFooting()]);
      final at40 = FootingsDesign(configAt(fcu: 40), [heavyFooting()]);
      // Punching and one-way shear go with sqrt(fcu): the depth a C40 footing
      // needs is not the depth a C30 footing needs.
      expect(
        at40.results.single.dPunching,
        lessThan(at30.results.single.dPunching),
      );
    });

    test('the grades survive the project file', () {
      FootingsProject.shared.setMaterials(fcu: 40, fy: 500);
      final json = FootingsProject.shared.configJson();
      expect(json['fcu'], 40);
      expect(json['fy'], 500);
      final back = FootingsProject.fromProjectJson({
        'list': [
          {
            'code': 'F1',
            'type': 1,
            'Pu': 8000.0,
            'b': 400.0,
            'h': 400.0,
            'Mx': 0.0,
            'My': 0.0,
            'moments': true,
            'dowels': 8,
          },
        ],
        'config': json,
      });
      expect(back!.config.fcu, 40);
      expect(back.config.fy, 500);
    });
  });

  group('D8 · the service ratio is the project\'s division', () {
    test('it has no default and the design refuses without it', () {
      expect(const FootingsConfig().serviceRatio, isNull);
      final none = FootingsDesign(configAt(serviceRatio: null), [
        heavyFooting(),
      ]);
      expect(none.results, isEmpty);
      expect(none.refusal, contains('dead-to-live'));
    });

    test('the project sets it from its own loads', () {
      FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
      FootingsProject.shared.setServiceRatio(
        const ServiceRatio(ratio: 1.32, raw: 1.32, capped: false),
      );
      expect(FootingsProject.shared.config.serviceRatio, 1.32);
      // Clearing it clears it: it used to return on null and keep the last one.
      FootingsProject.shared.setServiceRatio(null);
      expect(FootingsProject.shared.config.serviceRatio, isNull);
    });
  });

  group('D11/D12 · the stair is designed on the project\'s grade', () {
    test('a stair with no grade is refused, not designed on 25 MPa', () {
      expect(const StairInput(fy: 400, coverMm: 20).fcu, isNull);
      final space = StairSpaceSolver.solve(
        const StairSpaceInput(floorHeightMm: 3100, openingLengthMm: 4200),
      );
      final d = StairDetailer.detail(
        spaceInput: const StairSpaceInput(
          floorHeightMm: 3100,
          openingLengthMm: 4200,
        ),
        base: const StairInput(fy: 400, coverMm: 20),
        space: space,
      );
      expect(d.refused, isTrue);
      expect(d.refusal, contains('f_cu'));
      expect(d.marks, isEmpty);
    });

    test('the stair schedule and the beam schedule use one grade', () {
      final at30 = stairScheduleForBuilding(
        floorHeightMm: 3100,
        fcu: 30,
        fy: 400,
      );
      final at40 = stairScheduleForBuilding(
        floorHeightMm: 3100,
        fcu: 40,
        fy: 500,
      );
      // The note names the grades the caller passed, and the steel follows
      // them: one set cannot count two concretes.
      expect(at30.notes.join(' '), contains('this project'));
      expect(at30.notes.join(' '), contains('400'));
      expect(at40.notes.join(' '), contains('500'));
      // And the steel follows the grade: the flight's steel area is As ∝ 1/fy
      // over a concrete of fcu, so a C40/500 stair is not a C30/400 stair.
      final s30 = StairEngine.run(
        const StairInput(fcu: 30, fy: 400, coverMm: 20),
      );
      final s40 = StairEngine.run(
        const StairInput(fcu: 40, fy: 500, coverMm: 20),
      );
      expect(s40.asRequired, lessThan(s30.asRequired));
    });
  });

  group('D15/D13 · one value, one key', () {
    test('the aggregate screen\'s grade is the grade every screen reads', () {
      AppState.instance.project = null;
      final p = AppState.instance.startProjectIfNone('grades');
      // What the aggregate screen writes now, under the key the rest of the app
      // reads: it used to write module 'model' key 'fcu'.
      p.setValue('slab', 'fcu', 40.0);
      expect(materialsFromAppState().fcu, 40);
      expect(materialsFromAppState().unset, isNot(contains('f_cu')));
    });

    test('the slab cover is the cover module\'s, one key for one cover', () {
      AppState.instance.project = null;
      final p = AppState.instance.startProjectIfNone('cover');
      // The cover card's key. The slab screen used to write 'slab'/'cover', so
      // a 30 mm cover set on the card left the slab designing at 20.
      p.setValue('cover', 'slab', 30.0);
      expect(slabSettingsFromAppState().cover, 30);
    });
  });
}
