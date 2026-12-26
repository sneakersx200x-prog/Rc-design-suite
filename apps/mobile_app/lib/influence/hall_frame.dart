/// تحليل إطار القاعة: النوع اللي المحاضرة بتحدده، بأرقامه وصفحاته.
///
/// ٣ مفاصل: النظام محدد، فالحل مغلق ومكتوب هنا صريحاً (محاضرة 8، ص 5 و6).
/// ٢ مفصلي ومثبت: غير محدد، فبيتحل بمحرك الإطار نفسه اللي بيحل فريم المبنى،
/// ومفيش صيغة مغلقة بتتظاهر بالدقة.
library;

import 'dart:math' as math;

import 'frame_model.dart';
import 'frame_solver.dart';
import 'frame_system.dart';

/// هندسة إطار القاعة: البحر، الارتفاع، والمايل إن وجد.
class HallFrameGeometry {
  const HallFrameGeometry({
    required this.type,
    required this.spanM,
    required this.heightM,
    this.inclined = false,
    this.riseM = 0,
  });

  final HallFrameType type;
  final double spanM;

  /// ارتفاع العمود من القاعدة للمنسوب اللي الكمرة عنده.
  final double heightM;
  final bool inclined;

  /// ارتفاع قمة الإطار فوق الكمرة، للمايل فقط.
  final double riseM;

  /// البحر المايل L′: طول نصف الجملون من الكمرة للقمة × 2.
  double get inclinedSpanM {
    if (!inclined) return spanM;
    final half = math.sqrt(math.pow(spanM / 2, 2) + riseM * riseM);
    return 2 * half;
  }

  /// البحر اللي النسبة بتتطبق عليه: L للأفقي وL′ للمايل (محاضرة 8، ص 7).
  double get ratioSpanM => inclined ? inclinedSpanM : spanM;
}

/// نتيجة التحليل، وكل رقم معاه من أين جاء.
class HallFrameResult {
  HallFrameResult({
    required this.vKN,
    required this.hKN,
    required this.mEaveKNm,
    required this.mCrownKNm,
    required this.mBeamMaxKNm,
    required this.mBaseKNm,
    required this.method,
    required this.source,
    this.residual = 0,
    this.members = const [],
  });

  /// رد الفعل الرأسي عند كل قاعدة.
  final double vKN;

  /// الشد الأفقي عند القاعدة (الدفع).
  final double hKN;

  /// عزم عند وصلة الكمرة بالعمود.
  final double mEaveKNm;

  /// عزم عند القمة (صفر في ٣ مفاصل، لأنه مفصل).
  final double mCrownKNm;

  /// أقصى عزم في الكمرة بين الوصلة والقمة.
  final double mBeamMaxKNm;

  /// عزم عند القاعدة (صفر للمفصلي).
  final double mBaseKNm;

  final String method;
  final String source;
  final double residual;

  /// أقصى N وQ وM في كل عضو، لحد ما التصميم يقرأها. العضو اللي مش متحسب
  /// بيبان بقيمة صفر مع سبب في [method]، مش بيتشال من الجدول.
  final List<({String label, double nMax, double qMax, double mMax})> members;
}

/// تحليل الإطار تحت حمل رأسي منتظم w على الكمرة (kN/m على البحر الأفقي).
///
/// ٣ مفاصل مستقيم — حل مغلق:
///   V = wL/2 · H = wL²/(8h) · M_الوصلة = H·h = wL²/8 · M_القمة = 0
/// (المفصل عند القمة بيخلي عزمها صفر، فالكمرة من غير عزم في المنتصف).
HallFrameResult analyzeHallFrame(
  HallFrameGeometry g,
  double loadKNm, {
  int samples = 40,
}) {
  if (g.type == HallFrameType.threeHinged) {
    final l = g.spanM;
    // ارتفاع المفصل التالت فوق خط القواعد: لليفل هو ارتفاع العمود، وللمايل
    // ارتفاع العمود + ارتفاع القمة. الدفع بيتقاس على الارتفاع ده، مش على
    // ارتفاع العمود، لأن المفصل اللي بيقفل المعادلة هو مفصل القمة.
    final hCrown = g.heightM + (g.inclined ? g.riseM : 0);
    final v = loadKNm * l / 2;
    final thrust = loadKNm * l * l / (8 * hCrown);
    return HallFrameResult(
      vKN: v,
      hKN: thrust,
      mEaveKNm: thrust * g.heightM,
      mCrownKNm: 0,
      mBeamMaxKNm: thrust * g.heightM,
      mBaseKNm: 0,
      method: 'حل مغلق للإطار المحدد',
      source: 'محاضرة 8 ص 5 و6 (النظام محدد)',
      members: [
        // العمود: N = V، وQ = H ثابت، والعزم من صفر عند المفصل لعزم الوصلة
        (label: 'عمود', nMax: v, qMax: thrust, mMax: thrust * g.heightM),
        // الكمرة: N = H (ضغط)، وQ من V عند الوصلة لصفر عند القمة،
        // والعزم أقصاه عند الوصلة وصفر عند المفصل
        (label: 'كمرة', nMax: thrust, qMax: v, mMax: thrust * g.heightM),
      ],
    );
  }

  // غير محدد: بيتحل بمحرك الإطار، بنفس الأعضاء والقواعد
  final nodes = <FrameNode>[
    const FrameNode(0, 0),
    FrameNode(g.spanM, 0),
    FrameNode(0, g.heightM),
    FrameNode(g.spanM, g.heightM),
  ];
  final members = <FrameMember>[
    const FrameMember(
      0,
      2,
      label: 'عمود يسار',
      ea: 0.25,
      ei: 0.25 * 0.25 * 0.25 / 12,
    ),
    const FrameMember(
      1,
      3,
      label: 'عمود يمين',
      ea: 0.25,
      ei: 0.25 * 0.25 * 0.25 / 12,
    ),
    FrameMember(
      2,
      3,
      label: 'كمرة',
      ea: 0.25,
      ei: 0.25 * 0.25 * 0.25 / 12,
      loads: [MemberLoad.uniform(-loadKNm)],
    ),
  ];
  final base = g.type == HallFrameType.fixed
      ? FrameSupport.fixed
      : FrameSupport.pin;
  final model = FrameModel(
    nodes: nodes,
    members: members,
    supports: {0: base, 1: base},
  );
  final s = solveFrame(model);
  if (!s.ok) {
    return HallFrameResult(
      vKN: 0,
      hKN: 0,
      mEaveKNm: 0,
      mCrownKNm: 0,
      mBeamMaxKNm: 0,
      mBaseKNm: 0,
      method: 'الشكل غير مستقر',
      source: s.error ?? 'غير معروف',
      residual: s.globalResidual,
    );
  }
  final vLeft = s.reactions[0]!.$2;
  final hLeft = s.reactions[0]!.$1;
  final mBase = s.reactions[0]!.$3;
  final beamLen = g.spanM;
  var mBeamMax = 0.0;
  for (var k = 0; k <= samples; k++) {
    final m = s.at(2, beamLen * k / samples).m;
    if (m.abs() > mBeamMax.abs()) mBeamMax = m;
  }
  final memberForces =
      <({String label, double nMax, double qMax, double mMax})>[];
  for (var i = 0; i < model.members.length; i++) {
    final len = model.memberLength(model.members[i]);
    var nMax = 0.0, qMax = 0.0, mMax = 0.0;
    for (var k = 0; k <= samples; k++) {
      final st = s.at(i, len * k / samples);
      if (st.n.abs() > nMax.abs()) nMax = st.n;
      if (st.q.abs() > qMax.abs()) qMax = st.q;
      if (st.m.abs() > mMax.abs()) mMax = st.m;
    }
    memberForces.add((
      label: model.members[i].label,
      nMax: nMax,
      qMax: qMax,
      mMax: mMax,
    ));
  }

  return HallFrameResult(
    vKN: vLeft,
    hKN: hLeft.abs(),
    mEaveKNm: s.at(0, g.heightM).m,
    mCrownKNm: s.at(2, beamLen / 2).m,
    mBeamMaxKNm: mBeamMax,
    mBaseKNm: mBase,
    method: 'حل إطار غير محدد بمحرك الإطار',
    source: g.type == HallFrameType.fixed
        ? 'محاضرة 8 ص 12 (مثبت)'
        : 'محاضرة 8 ص 11 (2 مفصلي)',
    residual: s.globalResidual,
    members: memberForces,
  );
}
