// وصلة مونوليث: الجدول والهندسة والفحص — والصيغة الناقصة ترفض ولا تخمّن.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/joint_shear.dart';

void main() {
  test('جدول kj زي ما هو منقول، ونوع ٢ أصغر من نوع ١ في كل خانة', () {
    for (final pos in JointColumnPosition.values) {
      for (final c in JointConfinement.values) {
        final k = jointKj(position: pos, confinement: c);
        expect(k.type2, lessThan(k.type1), reason: '$pos $c');
      }
    }
    expect(
      jointKj(
        position: JointColumnPosition.continuous,
        confinement: JointConfinement.fourFaces,
      ).type1,
      2.0,
    );
    expect(
      jointKj(
        position: JointColumnPosition.continuous,
        confinement: JointConfinement.other,
      ).type2,
      0.9,
    );
    expect(
      jointKj(
        position: JointColumnPosition.terminating,
        confinement: JointConfinement.other,
      ).type2,
      0.6,
    );
    expect(jointLambda(JointType.type1), 1.00);
    expect(jointLambda(JointType.type2), 1.25);
  });

  test(
    'العرض الفعال: b_j = min(b + c₂, b + 2x) — وb + 2x بيسقف عند عرض العمود',
    () {
      // الحالة الحرجة: عمود 1071 وكمرة 300 في نص العمود → x = (1071−300)/2 = 385.5
      final ours = jointEffectiveArea(
        beamWidthMm: 300,
        columnWidthMm: 1071,
        columnDepthMm: 1071,
        beamAxisToColumnFaceMm: 385.5,
      );
      expect(ours.widthMm, closeTo(1071, 1e-9)); // b + 2x = 300 + 771 = 1071
      expect(ours.governing, 'b + 2x');
      expect(ours.ajMm2, closeTo(1071 * 1071, 1e-6));
      // b + c₂ = 1371 أكبر، فمش هو الحاكم
      expect(300 + 1071, greaterThan(ours.widthMm));

      // كمرة ضيقة جداً في عمود كبير: b + c₂ هو الأصغر
      final narrow = jointEffectiveArea(
        beamWidthMm: 100,
        columnWidthMm: 2000,
        columnDepthMm: 1000,
        beamAxisToColumnFaceMm: 950,
      );
      expect(narrow.widthMm, 1100); // b + c₂ = 1100 مقابل b + 2x = 2000
      expect(narrow.governing, 'b + c₂');
    },
  );

  test('الفحص: Q_ujmax ≤ kj·Aj·√(fcu/γc) — بالجذر، مش بدونها', () {
    // kj=1.6، Aj=360000، fcu=30، γc=1.5 → 1.6×360000×√20 = 2575.95 kN
    final r = jointShearCheck(qjuKN: 800, kj: 1.6, ajMm2: 360000, fcuMPa: 30);
    expect(r.capacityKN, closeTo(2575.949, 0.01));
    expect(r.pass, isTrue);
    expect(r.utilisation, closeTo(800 / 2575.949, 1e-6));
    // بدون الجذر كانت 11520 — أكبر 4.47 مرة، وده الغلط اللي اتصلّح
    expect(r.capacityKN, lessThan(11520 / 4.0));
    final bad = jointShearCheck(
      qjuKN: 3000,
      kj: 1.6,
      ajMm2: 360000,
      fcuMPa: 30,
    );
    expect(bad.pass, isFalse);
  });

  test('شرط الحصر: مساحة الكمرة ≥ ٠٫٧٥ من وجه الوصلة', () {
    // كمرة 300×1339 مقابل وجه عمود 1071×1071 → 35٪: مش حاصرة
    final no = jointConfinementCheck(
      beamAreaMm2: 300 * 1339,
      jointFaceAreaMm2: 1071 * 1071,
    );
    expect(no.ok, isFalse);
    expect(no.ratio, closeTo(401700 / 1147041, 1e-9));
    expect(no.note, contains('مش حاصرة'));
    // كمرة 700×1339 → 82٪: حاصرة
    final yes = jointConfinementCheck(
      beamAreaMm2: 700 * 1339,
      jointFaceAreaMm2: 1071 * 1071,
    );
    expect(yes.ok, isTrue);
  });

  test('Q_ujh: بيترفض من غير مساحة الحديد، وبيتحسب بالمعادلة لو موجودة', () {
    final blocked = jointHorizontalShear(
      internalJoint: false,
      asUpperMm2: null,
      asLowerMm2: null,
      asOppositeMm2: null,
      lambda: 1.0,
      fyMPa: 400,
      qucolKN: 0,
    );
    expect(blocked.qUjhKN, isNull);
    expect(blocked.blocked, contains('A_s'));

    // وصلة خارجية: علوي 1200، سفلي 800، λ=1، fy=400، γs=1.15 → الأكبر 417.39
    final ext = jointHorizontalShear(
      internalJoint: false,
      asUpperMm2: 1200,
      asLowerMm2: 800,
      asOppositeMm2: null,
      lambda: 1.0,
      fyMPa: 400,
      qucolKN: 0,
    );
    expect(ext.qUjhKN, closeTo(1200 * 400 / 1.15 / 1000, 0.01));

    // داخلية: [6-57a] = (1000+600)·1·400/1.15/1000 = 556.52 ، [6-57b] بنفس الأرقام
    final intl = jointHorizontalShear(
      internalJoint: true,
      asUpperMm2: 1000,
      asLowerMm2: 800,
      asOppositeMm2: 600,
      lambda: 1.0,
      fyMPa: 400,
      qucolKN: 0,
    );
    expect(intl.qUjhKN, closeTo((1000 + 600) * 400 / 1.15 / 1000, 0.01));
  });

  test('صيغة القص ترفض الشغل من غير ذراع بدل ما تخمّن', () {
    final blocked = elasticJointShear(m1KNm: 300, m2KNm: 280, leverArmM: null);
    expect(blocked.qBeamKN, isNull);
    expect(blocked.blocked, isNotNull);
    expect(blocked.blocked, contains('تخمين'));

    final ok = elasticJointShear(
      m1KNm: 300,
      m2KNm: 280,
      leverArmM: 0.55,
      qucolKN: 120,
    );
    // (300+280)/0.55 = 1054.5 − 120 = 934.5
    expect(ok.qBeamKN, closeTo(934.545, 0.01));
    expect(ok.blocked, isNull);

    // نوع (٢) بيضرب في 1.25
    final t2 = elasticJointShear(
      m1KNm: 300,
      m2KNm: 280,
      leverArmM: 0.55,
      qucolKN: 120,
      lambda: 1.25,
    );
    expect(t2.qBeamKN, closeTo(1.25 * 1054.545 - 120, 0.01));
  });

  test('s5 = MIN(8φ، 24φt، b/2، 150) — الحساب بالحدود مش رقم واحد', () {
    // φ16 وφt 8 وb = 450 → MIN(128، 192، 225، 150) = **128**، مش 150:
    // أصغر حد هو 8φ = 128، فـ150 مش حاكم (الحد اللي كتبه صاحب الطلب كان غلط حسابياً)
    final ex = criticalStirrupSpacing(phiLongMm: 16, phiTieMm: 8, bMinMm: 450);
    expect(ex.s5Mm, 128);
    expect(ex.terms, contains('128'));
    expect(ex.firstMm, 64);
    expect(ex.restMm, 200); // 2×128 = 256 والحد ٢٠٠ يحكم

    // عمودنا 1071: MIN(128، 192، 535.5، 150) = 128 — 8φ هو الحاكم
    final ours = criticalStirrupSpacing(
      phiLongMm: 16,
      phiTieMm: 8,
      bMinMm: 1071,
    );
    expect(ours.s5Mm, 128);
    expect(ours.governing, '8·φ_long');
    expect(ours.firstMm, 64);
    expect(ours.restMm, 200); // 2×128 = 256 والحد ٢٠٠ يحكم
  });
}
