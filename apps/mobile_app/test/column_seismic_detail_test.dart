// cl 6-8-2-2-3, printed p.6-84, and cl 6-8-2-3-2, printed p.6-87: the seismic
// detailing of a column, held to the grade the seismic screen carries.
//
// The numbers below are written by hand from the clause, not read back out of
// the engine: a test that asks the engine what the engine says checks nothing.
// The two grades are exercised separately, because the finding that started
// this work was a frame called adequate whose columns were detailed - or not
// detailed - as limited, and a single-grade test would have passed through it.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_seismic_detail.dart';
import 'package:astruct/seismic_engine.dart' show DuctilityLevel;

ColumnSeismicDetail _detail({
  bool? seismic = true,
  DuctilityLevel? grade = DuctilityLevel.limited,
  double b = 300,
  double h = 600,
  double clearHeight = 3000,
  double bar = 16,
  double stirrup = 8,
  double fy = 420,
  double fcu = 30,
  double pu = 1000,
  int barsOnFaceB = 4,
  int barsOnFaceH = 4,
  double tieEnd = 128,
  double tieMid = 200,
  double confine = 600,
  double? beamBar,
  double? sumColumn,
  double? sumBeam,
}) => columnSeismicDetail(
  seismic: seismic,
  grade: grade,
  bMm: b,
  hMm: h,
  clearHeightMm: clearHeight,
  barDiaMm: bar,
  stirrupDiaMm: stirrup,
  fyMpa: fy,
  fcuMpa: fcu,
  puKN: pu,
  barsOnFaceB: barsOnFaceB,
  barsOnFaceH: barsOnFaceH,
  tieEndMm: tieEnd,
  tieMidMm: tieMid,
  confineLengthMm: confine,
  beamBarDiaMm: beamBar,
  sumColumnMomentKNm: sumColumn,
  sumBeamMomentKNm: sumBeam,
);

void main() {
  group('limited ductility, cl 6-8-2-2-3 p.6-84', () {
    test('s0 is 8 d_b at f_y 420, and the row that carries it passes', () {
      final d = _detail();
      expect(d.heading, contains('6-8-2-2-3'));
      expect(d.rows.first.verdict, ColumnSeismicVerdict.pass);
      expect(d.rows.first.measured, contains('128'));
      expect(d.rows.first.measured, contains('8 d_b'));
      expect(d.rows.first.source, contains('p.6-84'));
      expect(d.failedCount, 0);
    });

    test('at f_y 500 the clause takes 6 d_b, and 128 mm is then too wide', () {
      final d = _detail(fy: 500);
      // 6 x 16 = 96 against 24 x 8 = 192, 300/2 = 150 and 150: 96 governs.
      expect(d.rows.first.measured, contains('96'));
      expect(d.rows.first.measured, contains('6 d_b'));
      expect(d.rows.first.verdict, ColumnSeismicVerdict.fail);
      expect(d.verdictWord, 'FAIL');
    });

    test('the section governs on a 250 mm side, and the row says so', () {
      final d = _detail(b: 250, tieEnd: 125, confine: 600);
      // 8 x 16 = 128 against 24 x 8 = 192, 250/2 = 125 and 150: 125 governs.
      expect(d.rows.first.measured, contains('125'));
      expect(d.rows.first.measured, contains('half the smaller side'));
      expect(d.rows.first.verdict, ColumnSeismicVerdict.pass);
    });

    test('outside the critical region the cap is 200 mm', () {
      final d = _detail(tieMid: 250);
      // 2 x 128 = 256, capped at 200: a row carrying 250 fails.
      expect(d.rows[2].measured, contains('200'));
      expect(d.rows[2].verdict, ColumnSeismicVerdict.fail);
    });

    test('the critical region is the largest of a sixth, the section, 500', () {
      final d = _detail(b: 250, h: 600, clearHeight: 1200, confine: 600);
      // 1200/6 = 200, the largest side is 600, the floor is 500: 600.
      expect(d.rows[3].measured, contains('600'));
      expect(d.rows[3].source, contains('p.6-80'));
      expect(d.rows[3].verdict, ColumnSeismicVerdict.pass);
    });

    test('two bars on a face is below the three the clause asks for', () {
      final d = _detail(barsOnFaceB: 2);
      expect(d.rows[4].verdict, ColumnSeismicVerdict.fail);
      expect(d.rows[4].source, contains('p.6-84'));
    });

    test('the first tie at s0/2 is not placed by the detail, and says so', () {
      final d = _detail();
      expect(d.rows[1].verdict, ColumnSeismicVerdict.notRead);
      expect(d.rows[1].requirement, contains('s0/2'));
    });

    test('the reversed-sign shear is not computed, and it is not a pass', () {
      final d = _detail();
      expect(d.rows[5].verdict, ColumnSeismicVerdict.notRead);
      expect(d.rows[5].measured, contains('not computed'));
      // One requirement unread keeps the block off PASS even with no failure.
      expect(d.verdictWord, 'NOT READ');
    });
  });

  group('adequate ductility, cl 6-8-2-3-2 p.6-87', () {
    test('a 250 mm side is below the 300 mm the clause requires', () {
      final d = _detail(grade: DuctilityLevel.adequate, b: 250);
      expect(d.rows.first.source, contains('p.6-87'));
      expect(d.rows.first.verdict, ColumnSeismicVerdict.fail);
      expect(d.rows.first.measured, contains('250'));
      expect(d.verdictWord, 'FAIL');
    });

    test('the 0.40 ratio is preferred, so below it the row is advisory', () {
      // A 200 mm side puts s0 at half the smaller dimension, 100 mm, so the
      // tie is given 96: the row under test here is the ratio, and a tie that
      // broke its own row would be the second failure this test then counts.
      final d = _detail(
        grade: DuctilityLevel.adequate,
        b: 200,
        h: 600,
        tieEnd: 96,
      );
      // 200 / 600 = 0.33, and the clause prints «يفضل» rather than a limit.
      expect(d.rows[1].verdict, ColumnSeismicVerdict.advisory);
      expect(d.rows[1].note, contains('preferred'));
      // Advisory is not a failure: the 200 mm side still fails its own row.
      expect(d.failedCount, 1);
    });

    test('20 d_b of the beam bar through the joint, on the smaller side', () {
      final d = _detail(
        grade: DuctilityLevel.adequate,
        b: 400,
        h: 600,
        beamBar: 16,
      );
      // 20 x 16 = 320 against 400: the bar rule is met.
      expect(d.rows[2].measured, contains('320'));
      expect(d.rows[2].verdict, ColumnSeismicVerdict.pass);

      final tight = _detail(
        grade: DuctilityLevel.adequate,
        b: 250,
        h: 600,
        beamBar: 16,
      );
      expect(tight.rows[2].verdict, ColumnSeismicVerdict.fail);
    });

    test('no beam bar stated: the row says so instead of passing', () {
      final d = _detail(grade: DuctilityLevel.adequate, b: 400);
      expect(d.rows[2].verdict, ColumnSeismicVerdict.notStated);
    });

    test('the strong-column order is not triggered below 0.04 A_g f_cu', () {
      // 0.04 x 300 x 600 x 30 / 1000 = 216 kN.
      final d = _detail(grade: DuctilityLevel.adequate, b: 300, pu: 200);
      expect(d.rows[3].verdict, ColumnSeismicVerdict.notApplicable);
      expect(d.rows[3].measured, contains('216'));
    });

    test('triggered, with no moments on the screen: not read, not passed', () {
      // 0.04 x 250 x 600 x 30 / 1000 = 180 kN, and P_u is 1000.
      final d = _detail(grade: DuctilityLevel.adequate, b: 250, pu: 1000);
      expect(d.rows[3].verdict, ColumnSeismicVerdict.notRead);
      expect(d.rows[3].measured, contains('180'));
      expect(d.rows[3].source, contains('6-62'));
    });

    test('with both sums the order is a number: 1.2 x sum M_g', () {
      final d = _detail(
        grade: DuctilityLevel.adequate,
        b: 250,
        pu: 1000,
        sumColumn: 300,
        sumBeam: 200,
      );
      // 1.2 x 200 = 240 against 300: met.
      expect(d.rows[3].verdict, ColumnSeismicVerdict.pass);

      final short = _detail(
        grade: DuctilityLevel.adequate,
        b: 250,
        pu: 1000,
        sumColumn: 200,
        sumBeam: 200,
      );
      expect(short.rows[3].verdict, ColumnSeismicVerdict.fail);
    });

    test('the tie row is held to 6-8-2-2-3, reached from 6-8-2-3-2 (و)', () {
      final d = _detail(grade: DuctilityLevel.adequate, b: 400);
      final tie = d.rows.last;
      // 8 x 16 = 128 governs on a 400 mm side, and the row carries 128.
      expect(tie.verdict, ColumnSeismicVerdict.pass);
      expect(tie.measured, contains('128'));
      expect(tie.source, contains('6-8-2-2-3'));
      expect(tie.source, contains('6-8-2-3-2'));
      // The printed self-reference is recorded, not read as a second clause.
      expect(tie.note, contains('self-reference'));
    });

    test('a wider tie than s0 fails the tie row too', () {
      final d = _detail(grade: DuctilityLevel.adequate, b: 400, tieEnd: 150);
      expect(d.rows.last.verdict, ColumnSeismicVerdict.fail);
    });
  });

  group('the general requirements, cl 6-8-1-3 p.6-80', () {
    test('the concrete grade of a seismic element is not below 25', () {
      final d = _detail();
      expect(d.general.length, 3);
      expect(d.general.first.source, contains('p.6-80'));
      expect(d.general.first.verdict, ColumnSeismicVerdict.pass);

      final lean = _detail(fcu: 20);
      expect(lean.general.first.verdict, ColumnSeismicVerdict.fail);
      expect(lean.verdictWord, 'FAIL');
    });

    test('plain bars are refused and the project does not say what it has', () {
      final d = _detail();
      expect(d.general[1].verdict, ColumnSeismicVerdict.notStated);
      expect(d.general[1].requirement, contains('plain round bars'));
    });

    test('effective stiffness is named, and not applied by the analysis', () {
      final d = _detail();
      expect(d.general[2].verdict, ColumnSeismicVerdict.notApplicable);
      expect(d.general[2].source, contains('6-1-7'));
      expect(d.general[2].measured, contains('gross section'));
    });

    test('a stated frame with no grade still prints the general block', () {
      final d = _detail(grade: null);
      expect(d.rows, isEmpty);
      expect(d.general.length, 3);
      expect(d.verdictWord, 'NOT STATED');
    });

    test('not a seismic frame: no general block either', () {
      final d = _detail(seismic: false);
      expect(d.general, isEmpty);
    });
  });

  group('the states before any clause is read', () {
    test('nobody has said whether the column is seismic', () {
      final d = _detail(seismic: null);
      expect(d.rows, isEmpty);
      expect(d.verdictWord, 'NOT STATED');
      expect(d.note, contains('neither'));
    });

    test('stated as not seismic', () {
      final d = _detail(seismic: false);
      expect(d.rows, isEmpty);
      expect(d.verdictWord, 'NOT APPLICABLE');
    });

    test('seismic, and the grade is not stated', () {
      final d = _detail(grade: null);
      expect(d.rows, isEmpty);
      expect(d.verdictWord, 'NOT STATED');
      expect(d.note, contains('seismic screen'));
    });

    test('below limited: neither clause, and the 0.85 R is named', () {
      final d = _detail(grade: DuctilityLevel.belowLimited);
      expect(d.rows, isEmpty);
      expect(d.verdictWord, 'NOT APPLICABLE');
      expect(d.note, contains('6-8-2-1'));
      expect(d.note, contains('85'));
    });
  });
}
