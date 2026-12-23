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

  test('تركيبة مش في المنقول: رفض بنصه، مفيش رقم', () {
    final r = developmentLengthMm(fcuMPa: 25, fyMPa: 400, barDiaMm: 16);
    expect(r.ldMm, isNull);
    expect(r.blocked, contains('25'));
    expect(r.blocked, contains('مش هخمّنه'));
    final f = developmentLengthMm(fcuMPa: 30, fyMPa: 360, barDiaMm: 16);
    expect(f.ldMm, isNull);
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
