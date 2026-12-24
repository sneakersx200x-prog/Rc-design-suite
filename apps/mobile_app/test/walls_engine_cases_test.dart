import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// Table 6-14 has three cases, and which one applies is the stress state of the
// section: the whole section in tension, the whole section in compression, or
// the section bent on one face. These tests read the state off the stresses and
// check the percentage each row asks for, as arithmetic worked by hand, so a
// return to "the sign of the moment picks the row" fails here.

const _t = 200.0;
const _lw = 4000.0;
const _ac = _t * _lw; // 800 000 mm2

WallInput wall({
  double n = 1500,
  double m = 150,
  double rho = 0.8,
  double fcu = 30,
  double fy = 240,
}) => WallInput(
  t: _t,
  hw: 3000,
  lw: _lw,
  lf: 3000,
  braced: true,
  support: Support.multiple,
  n: n,
  m: m,
  rho: rho,
  fcu: fcu,
  fy: fy,
);

String? textOf(WallInput i, String key) {
  for (final s in WallsEngine.run(i)) {
    if (s.key == key) return s.value;
  }
  return null;
}

StepValue? stepOf(WallInput i, String key) {
  for (final s in WallsEngine.run(i)) {
    if (s.key == key) return s;
  }
  return null;
}

/// The area the table row asks for: the row's percentage of the gross section.
String caseArea(double ratioPct) => fmt(ratioPct / 100.0 * _ac, 0);

void main() {
  test(
    'a section in full tension takes the 0.80 per cent row, not bending',
    () {
      // N pulls, so both faces are in tension whatever the moment does.
      final text = textOf(wall(n: -800, m: 100), 'vertical_steel')!;
      expect(text, contains(caseArea(0.80)));
      expect(text, contains('the whole section in tension'));
      // The bending row for mild steel asks 0.25 per cent, a third as much.
      expect(text, isNot(contains('As ≥ ${caseArea(0.25)} مم²')));
    },
  );

  test('high strength steel in full tension takes 0.45, not 0.80', () {
    final text = textOf(wall(n: -800, m: 100, fy: 400), 'vertical_steel')!;
    expect(text, contains(caseArea(0.45)));
    expect(text, contains('the whole section in tension'));
  });

  test('a section in full compression takes the 0.40 per cent row', () {
    // Big axial, no moment: both faces are in compression.
    final text = textOf(wall(n: 2000, m: 0), 'vertical_steel')!;
    expect(text, contains(caseArea(0.40)));
    expect(text, contains('the whole section in compression'));
  });

  test('a section bent on one face takes 0.25 mild, 0.15 or 0.18 high', () {
    // One face tension, the other compression: the moment does bend the section.
    const bent = WallInput(
      t: _t,
      hw: 3000,
      lw: _lw,
      lf: 3000,
      braced: true,
      support: Support.multiple,
      n: 300,
      m: 200,
      rho: 0.8,
      fcu: 30,
      fy: 240,
    );
    expect(textOf(bent, 'vertical_steel'), contains(caseArea(0.25)));
    expect(
      textOf(bent, 'vertical_steel'),
      contains('the section bent on one face'),
    );
    // High strength: 0.15 up to fcu 30, 0.18 from 40, linear between.
    String high(double fcu) {
      final w = WallInput(
        t: _t,
        hw: 3000,
        lw: _lw,
        lf: 3000,
        braced: true,
        support: Support.multiple,
        n: 300,
        m: 200,
        rho: 0.8,
        fcu: fcu,
        fy: 400,
      );
      return textOf(w, 'vertical_steel')!;
    }

    expect(high(30), contains(caseArea(0.15)));
    expect(high(40), contains(caseArea(0.18)));
    expect(high(35), contains(caseArea(0.15 + 0.03 * 0.5)));
  });

  test('the 0.5 per cent floor is on A_creq, not on the gross section', () {
    // Axial 3200 kN with a moment big enough to put one face in tension: the
    // bending row asks 0.25 per cent of the gross section, and the floor asks
    // 0.5 per cent of the concrete area the axial capacity needs. Here the
    // floor is the larger of the two, and it is smaller than 0.5 per cent of
    // the gross section would be, so the two bases cannot be confused.
    final text = textOf(wall(n: 3200, m: 2200), 'vertical_steel')!;
    const k = 0.5; // hw / lf = 1, more than one support: k = 1.5 - 1
    final slenderness = k * 3000 / (32 * _t);
    final aCreq =
        3200 * 1000 / (0.8 * 0.35 * 30 * (1 - slenderness * slenderness));
    final floor = 0.005 * aCreq;
    final row = 0.25 / 100 * _ac;
    expect(floor, greaterThan(row)); // the floor governs in this wall
    expect(floor, lessThan(0.005 * _ac)); // and it is not 0.5 per cent of Ac
    expect(text, contains(fmt(floor, 0)));
    expect(text, contains(fmt(aCreq, 0)));
    expect(text, contains('الحاكم: الأرضية'));
    expect(text, isNot(contains(fmt(0.005 * _ac, 0))));
  });

  test('no vertical steel is the plain-concrete class, and that is REVIEW', () {
    final steps = WallsEngine.run(wall(rho: 0));
    expect(steps, hasLength(1));
    final s = steps.single;
    expect(s.computed, isFalse);
    expect(s.value, isNull);
    expect(s.reason, contains('٦-٥-٣'));
    expect(s.reason, contains('REVIEW'));
    // It must not hand back a steel percentage for a class it did not design.
    expect(s.reason, isNot(contains('As ≥')));
  });

  test('no axial and no moment cannot pick a row of 6-14, so REVIEW', () {
    final steps = WallsEngine.run(wall(n: 0, m: 0));
    expect(steps, hasLength(1));
    final s = steps.single;
    expect(s.computed, isFalse);
    expect(s.reason, contains('REVIEW'));
    expect(s.reason, contains('حالة القطاع'));
  });

  test('the simplified-method gate reads the steel area, not a bare ratio', () {
    // rho 0.3 per cent is 2400 mm2 on this section; the compression row asks
    // 0.40 per cent of the gross section, 3200 mm2, so the gate must fail even
    // though 0.30 is not far from a floor of 0.50 in ratio terms.
    final w = wall(n: 2000, m: 0, rho: 0.3);
    final method = stepOf(w, 'method')!;
    expect(method.value, contains(fmt(0.3 / 100 * _ac, 0)));
    expect(method.value, contains(fmt(0.40 / 100 * _ac, 0)));
    expect(method.value, contains('ب (التسليح)'));
  });
}
