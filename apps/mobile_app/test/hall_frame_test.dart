// إطار القاعة: ٣ مفاصل له حل مغلق، والنتيجة لازم تطابقه بالحرف.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/frame_model.dart';
import 'package:astruct/influence/frame_solver.dart';
import 'package:astruct/influence/frame_system.dart';
import 'package:astruct/influence/hall_frame.dart';

/// دفع القاعدة من الحل العام، والمفصل عند القمة ممثّل بعضو قصير جساءته
/// بتتناقص — يعني المفصل بيتحقق كحدّ، مش بيتفترض.
double _thrustFromMatrix({
  required double spanM,
  required double heightM,
  required double w,
  required double stubEi,
  double stub = 0.05,
}) {
  // نصف طول العضو اللي بيمثل المفصل
  final nodes = <FrameNode>[
    const FrameNode(0, 0),
    FrameNode(spanM, 0),
    FrameNode(0, heightM),
    FrameNode(spanM, heightM),
    FrameNode(spanM / 2 - stub, heightM),
    FrameNode(spanM / 2 + stub, heightM),
  ];
  const col = 0.25;
  final model = FrameModel(
    nodes: nodes,
    members: [
      FrameMember(
        0,
        2,
        label: 'عمود يسار',
        ea: col * col,
        ei: col * col * col * col / 12,
      ),
      FrameMember(
        1,
        3,
        label: 'عمود يمين',
        ea: col * col,
        ei: col * col * col * col / 12,
      ),
      FrameMember(
        2,
        4,
        label: 'كمرة يسار',
        ea: 0.25,
        ei: 0.25 * 0.25 * 0.25 / 12,
        loads: const [MemberLoad.uniform(-20)],
      ),
      FrameMember(4, 5, label: 'مفصل', ea: 0.25, ei: stubEi),
      FrameMember(
        5,
        3,
        label: 'كمرة يمين',
        ea: 0.25,
        ei: 0.25 * 0.25 * 0.25 / 12,
        loads: const [MemberLoad.uniform(-20)],
      ),
    ],
    supports: const {0: FrameSupport.pin, 1: FrameSupport.pin},
  );
  final s = solveFrame(model);
  expect(s.ok, isTrue, reason: s.error);
  return s.reactions[0]!.$1.abs();
}

void main() {
  test('٣ مفاصل: الحل المغلق بالحرف (H = wL²/8h)', () {
    // L = 20 م، h = 6 م، w = 20 kN/m
    const g = HallFrameGeometry(
      type: HallFrameType.threeHinged,
      spanM: 20,
      heightM: 6,
    );
    final r = analyzeHallFrame(g, 20);
    expect(r.vKN, closeTo(200, 1e-9)); // wL/2
    // H = 20 × 400 / (8 × 6) = 166.67 kN
    expect(r.hKN, closeTo(166.667, 0.001));
    // M الوصلة = H·h = wL²/8 = 1000 kN·m
    expect(r.mEaveKNm, closeTo(1000, 0.001));
    expect(r.mEaveKNm, closeTo(20 * 400 / 8, 1e-9));
    expect(r.mCrownKNm, 0);
    expect(r.mBaseKNm, 0);
  });

  test('الحل المغلق يطابق الحل العام على ٣ نسب عمق/بحر', () {
    final closed = analyzeHallFrame(
      const HallFrameGeometry(
        type: HallFrameType.threeHinged,
        spanM: 20,
        heightM: 6,
      ),
      20,
    );
    final gaps = <String, double>{};
    for (final ei in [1e-4, 1e-6, 1e-8, 1e-10]) {
      final h = _thrustFromMatrix(spanM: 20, heightM: 6, w: 20, stubEi: ei);
      gaps['ei=$ei'] = (h - closed.hKN).abs();
    }
    // ignore: avoid_print
    print('الفرق بين الحل العام والمغلق في الدفع: $gaps');
    final v = gaps.values.toList();
    for (var i = 1; i < v.length; i++) {
      expect(
        v[i],
        lessThan(v[i - 1]),
        reason: 'الفرق لازم يقل مع تناقص جساءة المفصل',
      );
    }
    expect(v.last, lessThan(2.0));
    // والفرق الباقي من طول العضو نفسه: لما يقصر، الفرق يقل
    final shortStub = _thrustFromMatrix(
      spanM: 20,
      heightM: 6,
      w: 20,
      stubEi: 1e-10,
      stub: 0.01,
    );
    expect((shortStub - closed.hKN).abs(), lessThan(v.last));
    expect((shortStub - closed.hKN).abs(), lessThan(0.5));

    for (final h in [4.0, 6.0, 9.0]) {
      final c = analyzeHallFrame(
        HallFrameGeometry(
          type: HallFrameType.threeHinged,
          spanM: 20,
          heightM: h,
        ),
        20,
      );
      final m = _thrustFromMatrix(
        spanM: 20,
        heightM: h,
        w: 20,
        stubEi: 1e-10,
        stub: 0.01,
      );
      expect(m, closeTo(c.hKN, 1.0), reason: 'h = $h');
    }
  });

  test('٣ مفاصل: عزم الوصلة مستقل عن ارتفاع العمود', () {
    for (final h in [4.0, 6.0, 9.0]) {
      final r = analyzeHallFrame(
        HallFrameGeometry(
          type: HallFrameType.threeHinged,
          spanM: 20,
          heightM: h,
        ),
        20,
      );
      expect(r.mEaveKNm, closeTo(1000, 1e-6), reason: 'h = $h');
      // والدفع بيتناسب عكسياً مع الارتفاع
      expect(r.hKN, closeTo(20 * 400 / (8 * h), 1e-9));
    }
  });

  test('٢ مفصلي: اتزان كامل، والقاعدة المفصلية من غير عزم', () {
    const g = HallFrameGeometry(
      type: HallFrameType.twoHinged,
      spanM: 20,
      heightM: 6,
    );
    final r = analyzeHallFrame(g, 20);
    // الرأسي الكلي = wL
    expect(r.vKN * 2, closeTo(400, 1e-6));
    // القاعدة المفصلية: عزم صفر
    expect(r.mBaseKNm.abs(), lessThan(1e-6));
    // الكمرة فيها عزم موجب في المنتصف، والوصلة سالبة
    expect(r.mBeamMaxKNm.abs(), greaterThan(1));
    expect(r.mEaveKNm, lessThan(0));
    // والدفع أقل من حالة ٣ مفاصل بنفس الأبعاد (الكمرة الصلبة بتشارك)
    final three = analyzeHallFrame(
      const HallFrameGeometry(
        type: HallFrameType.threeHinged,
        spanM: 20,
        heightM: 6,
      ),
      20,
    );
    expect(r.hKN, lessThan(three.hKN));
  });

  test('مثبت: القاعدة بتاخد عزم، والمفصلي لأ', () {
    const fixed = HallFrameGeometry(
      type: HallFrameType.fixed,
      spanM: 20,
      heightM: 6,
    );
    final f = analyzeHallFrame(fixed, 20);
    expect(f.mBaseKNm.abs(), greaterThan(1));
    expect(f.residual, lessThan(1e-6));
    // عزم الوصلة في المثبت أقل من ٣ مفاصل: الجساءة بتوزع
    final three = analyzeHallFrame(
      const HallFrameGeometry(
        type: HallFrameType.threeHinged,
        spanM: 20,
        heightM: 6,
      ),
      20,
    );
    expect(f.mEaveKNm.abs(), lessThan(three.mEaveKNm.abs()));
  });

  test('المايل: النسبة بتتطبق على L′', () {
    const g = HallFrameGeometry(
      type: HallFrameType.twoHinged,
      spanM: 20,
      heightM: 6,
      inclined: true,
      riseM: 3,
    );
    // نصف البحر 10، والارتفاع 3 → L′ = 2 × √(100+9) = 20.88 م
    expect(g.inclinedSpanM, closeTo(20.8806, 0.001));
    final d = frameDepthMm(
      HallFrameType.twoHinged,
      g.spanM,
      inclined: true,
      inclinedSpanM: g.inclinedSpanM,
    );
    // العمق على L′ لا على 20: 20.88/14 = 1.49 م
    expect(d.shallowestMm, closeTo(1491.5, 1));
    expect(d.shallowestMm, greaterThan(20 / 14 * 1000));
  });
}
