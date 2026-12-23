// A_st لكانات الوصلة: المحرك مقابل المعادلة المكتوبة (Eq 6-63a/b، PDF p. 282).
//
// المعادلة:
//   base  = s·y1·(f_cu/γ_c)/(f_yst/γ_s)
//   A_st  = 0.313·base·(A_g/A_k − 1)        (6-63a)
//   A_str = 0.1·base                        (6-63b)
//   المطلوب = الأكبر
//
// التست بيحسب بالمعادلة هنا بنفسه (مش بياخد أرقام المحرك) ويقارن.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/joint_shear.dart';

void main() {
  // نفس مدخلات بطاقة الوصلة على الشاشة
  const colMm = 1071.4;
  const coverMm = 40.0;
  const tieDiaMm = 8.0;
  const sMm = 128.0; // s5 من سطر الكانات
  const fcu = 30.0;
  const fyst = 400.0;
  const gammaC = 1.5;
  const gammaS = 1.15;

  final coreMm = colMm - 2 * (coverMm + tieDiaMm);
  final agMm2 = colMm * colMm;
  final akMm2 = coreMm * coreMm;

  final r = jointStirrupArea(
    sMm: sMm,
    y1Mm: coreMm,
    agMm2: agMm2,
    akMm2: akMm2,
    fcuMPa: fcu,
    fystMPa: fyst,
  );

  // الحساب المستقل بالمعادلة
  final baseClosed = sMm * coreMm * (fcu / gammaC) / (fyst / gammaS);
  final aClosed = 0.313 * baseClosed * (agMm2 / akMm2 - 1);
  final bClosed = 0.1 * baseClosed;
  final requiredClosed = math.max(aClosed, bClosed);

  group('A_st — المحرك مقابل المعادلة', () {
    test('base مطابق للمعادلة', () {
      expect(r.base, closeTo(baseClosed, 1e-6));
      expect(r.base, closeTo(7179.2, 1.0));
    });

    test('6-63a و 6-63b مطابقين', () {
      expect(r.eqAMm2, closeTo(aClosed, 1e-6));
      expect(r.eqBMm2, closeTo(bClosed, 1e-6));
      expect(r.eqBMm2, closeTo(717.9, 0.5));
    });

    test('المطلوب = الأكبر، والحاكم مكتوب صح', () {
      expect(r.requiredMm2, closeTo(requiredClosed, 1e-6));
      expect(r.requiredMm2, closeTo(717.92, 1.0));
      expect(r.governing, bClosed >= aClosed ? 'A_str' : 'A_st');
      expect(r.governing, 'A_str');
    });

    test('التعويض اللي على الشاشة بيرجّع نفس الناتج', () {
      // نفس الأرقام اللي بتتكتب في سطر المعادلة
      final shown = 0.313 * r.base * (r.agMm2 / r.akMm2 - 1);
      final shownB = 0.1 * r.base;
      expect(
        math.max(shown, shownB),
        closeTo(r.requiredMm2, 1e-6),
        reason: 'الرقم اللي على الشاشة لازم يساوي اللي المعادلة بتحسبه',
      );
      // نسبة الحصر
      expect(r.agMm2 / r.akMm2, closeTo(1.2066, 0.001));
    });
  });
}
