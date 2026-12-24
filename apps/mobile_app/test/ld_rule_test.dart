import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ld_rule.dart';

// His ladder, checked against his own three cells: Bars L39, L40 and L41 on his
// beam B12 at fcu 30, a 16 mm bottom bar, a 12 mm top bar and a 16 mm extra top
// bar. The numbers are his: 800, 780 and 1040 mm.

void main() {
  const ld = LdRule(fcu: 30);

  test('the fcu bands are the nested IF in his cell', () {
    expect(const LdRule(fcu: 20).k, 60);
    expect(const LdRule(fcu: 25).k, 55);
    expect(const LdRule(fcu: 30).k, 50);
    expect(const LdRule(fcu: 35).k, 45);
    expect(const LdRule(fcu: 40).k, 42);
    expect(const LdRule(fcu: 45).k, 40);
  });

  test('his three values, exactly', () {
    expect(ld.forBar(16), 800); // L39, bottom
    expect(ld.forBar(12, top: true), 780); // L40, top
    expect(ld.forBar(16, top: true), 1040); // L41, extra top
  });

  test('40 d and the 300 mm floor both hold', () {
    // A small bar is governed by 40 d at fcu 30 (50 d is larger, so K wins):
    // what the floor governs is a bar so small that even 40 d is under 300.
    expect(ld.forBar(6), 300);
    expect(ld.forBar(25), 1250); // 50 d
  });

  test('his anchorage check, in his three words', () {
    expect(ld.check(availableMm: 800, diameterMm: 16), 'ℹ كافٍ');
    expect(ld.check(availableMm: 600, diameterMm: 16), '⚠ بخطاف');
    expect(ld.check(availableMm: 300, diameterMm: 16), '⚠ قصير');
    expect(LdRule.english('ℹ كافٍ'), 'sufficient');
    expect(LdRule.english('⚠ بخطاف'), 'with hook');
    expect(LdRule.english('⚠ قصير'), 'short');
  });

  test('the anchorage a cut length gives, as his M39 to M41 read it', () {
    // His B12 bottom bar: cut 6.60 m on a 6.00 m span, half of what is past.
    expect(LdRule.availableFromCut(cutM: 6.6, spanM: 6.0), closeTo(300, 1e-6));
    // An extra top bar carries all of it.
    expect(
      LdRule.availableFromCut(cutM: 1.65, spanM: 1.5, extra: true),
      closeTo(150, 1e-6),
    );
  });
}
