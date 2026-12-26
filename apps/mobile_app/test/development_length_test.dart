import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/development_length.dart';

void main() {
  test('الصف المنقول: fcu 30 وfy 400 وφ16 ← 800 مم', () {
    final r = developmentLengthMm(fcuMPa: 30, fyMPa: 400, barDiaMm: 16);
    expect(r.ldMm, closeTo(800, 1e-9));
    expect(r.blocked, isNull);
    expect(kLdBarRatio, 50);
  });

  test('قطر تاني على نفس fcu وfy: بنسبته، والسبب مكتوب', () {
    expect(
      developmentLengthMm(fcuMPa: 30, fyMPa: 400, barDiaMm: 20).ldMm,
      closeTo(1000, 1e-9),
    );
    expect(
      developmentLengthMm(fcuMPa: 30, fyMPa: 400, barDiaMm: 12).ldMm,
      closeTo(600, 1e-9),
    );
    expect(
      developmentLengthMm(fcuMPa: 30, fyMPa: 400, barDiaMm: 12).basis,
      contains('50φ'),
    );
  });

  // This test used to assert a refusal: outside the one transcribed row the
  // function returned no length and said it would not guess. The equation now
  // answers instead, with the code's own 35 phi / 400 floor, and the
  // transcribed row still governs where it exists - so the refusal is gone by
  // design and the numbers below are the equation's own.
  test('تركيبة مش في المنقول: المعادلة بترد، والأرضية 35φ/400', () {
    final r = developmentLengthMm(fcuMPa: 25, fyMPa: 400, barDiaMm: 16);
    expect(r.blocked, isNull);
    expect(r.ldMm, closeTo(852, 1.0));
    final f = developmentLengthMm(fcuMPa: 25, fyMPa: 240, barDiaMm: 16);
    expect(f.ldMm, closeTo(560, 1.0));
    final g = developmentLengthMm(fcuMPa: 30, fyMPa: 240, barDiaMm: 16);
    expect(g.ldMm, closeTo(560, 1.0));
  });

  test('الاستقامة: نصف عمق العمود مقابل Ld', () {
    final ok = continuityCheck(ldMm: 800, columnDepthMm: 1800);
    expect(ok.straightOk, isTrue);
    expect(ok.note, contains('900'));
    final notOk = continuityCheck(ldMm: 800, columnDepthMm: 600);
    expect(notOk.straightOk, isFalse);
    expect(notOk.note, contains('انحناء'));
  });
}
