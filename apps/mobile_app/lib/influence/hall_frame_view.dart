/// شاشة إطار القاعة: النوع من التربة، والعمق من النسبة، والوصلة من الجساءة،
/// وكل رقم مكتوب جنبه صفحته في المحاضرة.
library;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../bar_schedule.dart';
import '../beam_engine.dart';
import '../design/system/tokens.dart';
import 'equation.dart';
import 'development_length.dart';
import 'frame_system.dart';
import 'hall_frame.dart';

import 'dart:math' as math;

import 'influence_painters.dart';
import 'joint_detail_painter.dart';
import 'joint_shear.dart';

class HallFrameView extends StatefulWidget {
  const HallFrameView({super.key});

  @override
  State<HallFrameView> createState() => _HallFrameViewState();
}

class _HallFrameViewState extends State<HallFrameView> {
  FrameSoil _soil = FrameSoil.none;
  HallFrameType _type = HallFrameType.twoHinged;
  double _spanM = 20;
  double _heightM = 6;
  bool _inclined = false;
  double _riseM = 3;
  double? _beamDepthMm;
  double? _columnDepthMm;

  /// البحرية بين الكمرات الثانوية: المحاضرة تعطيها 2→6 م (محاضرة 8 ص 3).
  double _secondarySpacingM = 4;

  /// إطار جاسئ مستقل: الوصلة مونوليث والقاعدة مثبتة، والحديد مستمر.
  bool _monolithic = false;
  JointType _jointType = JointType.type2;

  /// عمود القاعة بينتهي عند وصلة الكمرة، فهو «منتهي» لا «مستمر»، والصف اللي
  /// بيحكم kj هو صف الأعمدة المنتهية في جدول ٦-١٥.
  JointColumnPosition _jointPosition = JointColumnPosition.continuous;
  JointConfinement _confinement = JointConfinement.fourFaces;
  double _beamWidthMm = 300;
  double _qucolKN = 0;

  /// The project's design load, or zero while a load is missing: this page is
  /// a joint check on a section he types, and the screen says the loads are not
  /// entered rather than designing on the app's own number.
  double get _arealKNm2 => AppState.instance.loads.factoredKnm2 ?? 0;
  double get _loadKNm => _arealKNm2 * _secondarySpacingM;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    // درجات المشروع، مش ٣٠/٤٠٠ المكتوبة. الوصلة كانت بتتحسب على ٣٠ للخرسانة
    // و٤٠٠ للحديد مهما كان مشروعه، ولو المشروع مش حامل درجاته اللوحة بتفضل
    // تشتغل على الزوج ده — لكن بتقول على وشها إنه افتراضي للعرض، لأن رقم
    // التفصيلة ده بيقراه اللي بيفتح اللوحة قبل ما يدخل مشروع.
    final materials = materialsFromAppState();
    final fcuMpa = materials.fcu;
    final fyMpa = materials.fy;
    // The project's grades or nothing. A detail drawn on 30 and 400 is a detail
    // for another building, and a number printed beside it would be read as
    // this building's: the board says what it is missing instead.
    if (fcuMpa == null || fyMpa == null) {
      return _MissingGrades(palette: p);
    }
    // المونوليث يفرض قاعدة مثبتة: النوع المعروض والمحسوب واحد.
    final typeUsed = _monolithic ? HallFrameType.fixed : _type;
    final g = HallFrameGeometry(
      type: typeUsed,
      spanM: _spanM,
      heightM: _heightM,
      inclined: _inclined,
      riseM: _riseM,
    );
    final depth = frameDepthMm(
      typeUsed,
      _spanM,
      inclined: _inclined,
      inclinedSpanM: g.inclinedSpanM,
    );
    final beamMm = _beamDepthMm ?? (depth.shallowestMm + depth.deepestMm) / 2;
    final colMm = _columnDepthMm ?? beamMm * 0.8;
    final joint = jointType(
      beamDepthM: beamMm / 1000,
      columnDepthM: colMm / 1000,
    );
    final conflict = typeConflict(_soil, _spanM, typeUsed);
    final suggest = suggestType(_soil, _spanM);
    final result = analyzeHallFrame(g, _loadKNm);
    final monolithicResult = result;
    // شرط الحصر (بند ٦-٥-١-٢): لو مساحة الكمرة أقل من ٠٫٧٥ من وجه الوصلة،
    // الكمرة مش حاصرة وkj ياخد صف «غير ذلك» — الرقم بيقل.
    final confCheck = jointConfinementCheck(
      beamAreaMm2: _beamWidthMm * beamMm,
      jointFaceAreaMm2: colMm * colMm,
    );
    // شرط الحصر لكل وصلة على حدة: الكمرة تُعتبر حاصرة لو مساحتها ≥ ٠٫٧٥ من
    // مساحة وجه الوصلة المقابل. مش حاصرة → صف «غير ذلك» في نفس الجدول.
    final kj = jointKj(
      position: _jointPosition,
      confinement: confCheck.ok ? _confinement : JointConfinement.other,
    );
    final kjUsed = _jointType == JointType.type1 ? kj.type1 : kj.type2;
    final lambda = jointLambda(_jointType);
    final area = jointEffectiveArea(
      beamWidthMm: _beamWidthMm,
      columnWidthMm: colMm,
      columnDepthMm: colMm,
      beamAxisToColumnFaceMm: (colMm - _beamWidthMm) / 2,
    );
    // وصلة القاعة فيها كمرة واحدة: عزمها عند وش العمود هو M1، ومفيش كمرة
    // تانية على الوش المقابل فـ M2 = 0. عزم العمود عند نفس الوش = عزم الكمرة
    // باتزان العقدة، فمش بيتضاف تاني.
    final demand = elasticJointShear(
      m1KNm: monolithicResult.mEaveKNm,
      m2KNm: 0,
      leverArmM: beamMm * 0.9 / 1000,
      qucolKN: _qucolKN,
      lambda: lambda,
    );
    final check = demand.qBeamKN == null
        ? null
        : jointShearCheck(
            qjuKN: demand.qBeamKN!,
            kj: kjUsed,
            ajMm2: area.ajMm2,
            fcuMPa: fcuMpa,
          );
    final stirrups = criticalStirrupSpacing(
      phiLongMm: 16,
      phiTieMm: 8,
      bMinMm: colMm,
    );
    // كانات الوصلة: A_st (٦-٦٣-أ/ب) — الغطا ٤٠ مم وقطر الكانة ٨ مم، فالقلب
    // (العمود − ٢×(غطا + قطر الكانة)) على كل جانب.
    const coverMm = 40.0;
    const tieDiaMm = 8.0;
    final coreMm = colMm - 2 * (coverMm + tieDiaMm);
    final agMm2 = colMm * colMm;
    final akMm2 = coreMm * coreMm;
    final aSt = jointStirrupArea(
      sMm: stirrups.s5Mm,
      y1Mm: coreMm,
      agMm2: agMm2,
      akMm2: akMm2,
      fcuMPa: fcuMpa,
      fystMPa: fyMpa,
    );
    const branches = 4;
    final aStProvidedMm2 = branches * math.pi * tieDiaMm * tieDiaMm / 4;
    final aStShort = aStProvidedMm2 < aSt.requiredMm2;
    final aStProposal = stirrupProposal(requiredMm2: aSt.requiredMm2);
    final hook = hookDevelopmentLength(fyMPa: fyMpa, fcuMPa: fcuMpa, phiMm: 16);
    // A_s عند وش العمود من محرك الكمرة نفسه (designBeam): العزم السالب عند
    // الوش بيدي حديد علوي، والعزم الموجب بيدي سفلي — والأكبر هو اللي بيدخل
    // في Q_ujh. مفيش رقم مخترع: المصدر مكتوب على اللوحة.
    final faceMomentKNm = monolithicResult.mEaveKNm.abs();
    final beamDesign = designBeam(
      width: _beamWidthMm,
      depth: beamMm,
      fcu: fcuMpa,
      fy: fyMpa,
      cover: coverMm,
      bottomBar: 16,
      topBar: 16,
      stirrup: tieDiaMm,
      muPos: 0,
      muNegLeft: faceMomentKNm,
      muNegRight: 0,
      qSupport: 0,
    );
    final asFaceTopMm2 = beamDesign.asNegLeft;
    final asFaceBottomMm2 = beamDesign.asPos;
    // الكود بيستخدم الحديد الموضوع فعلاً مش المطلوب: chooseBars بيختار
    // تركيبة أسياخ من الأقطار المتاحة، والمساحة المختارة هي As provided.
    final faceBars = chooseBars(
      requiredMm2: math.max(asFaceTopMm2, asFaceBottomMm2),
      lengthM: _spanM,
      position: 'علوي عند وش العمود',
      mark: 'J1',
    );
    final asProvidedMm2 = faceBars.areaMm2 > 0
        ? faceBars.areaMm2
        : math.max(asFaceTopMm2, asFaceBottomMm2);
    final qujh = jointHorizontalShear(
      internalJoint: false,
      asUpperMm2: asProvidedMm2,
      asLowerMm2: asFaceBottomMm2,
      asOppositeMm2: null,
      lambda: lambda,
      fyMPa: 400,
      qucolKN: _qucolKN,
    );
    final qujhPass =
        qujh.qUjhKN != null &&
        check != null &&
        qujh.qUjhKN! <= check.capacityKN;
    final qujhUtil =
        (qujh.qUjhKN != null && check != null && check.capacityKN > 0)
        ? qujh.qUjhKN! / check.capacityKN
        : null;
    final ld = developmentLengthMm(fcuMPa: fcuMpa, fyMPa: fyMpa, barDiaMm: 16);
    final continuity = ld.ldMm == null
        ? null
        : continuityCheck(ldMm: ld.ldMm!, columnDepthMm: colMm);
    final hinge = realHingeDimensions(
      t1Mm: beamMm,
      t2Mm: beamMm,
      yMm: _heightM * 1000,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(p, [
          Text(
            'إطار القاعة — النوع من التربة، والعمق من النسبة',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'التربة',
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                'ضعيفة (طفلة)',
                _soil == FrameSoil.weak,
                () => setState(() => _soil = FrameSoil.weak),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'مفيش بيانات',
                _soil == FrameSoil.none,
                () => setState(() => _soil = FrameSoil.none),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'صلبة',
                _soil == FrameSoil.hard,
                () => setState(() => _soil = FrameSoil.hard),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'المحاضرة تختار لـ${soilLabel(_soil)} وبحر ${_spanM.toStringAsFixed(1)} م: '
            '${typeLabel(suggest.type)} — ${suggest.reason} (${suggest.source})',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
        ]),
        _card(p, [
          Row(
            children: [
              Text(
                'النظام',
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                'إطار عادي',
                !_monolithic,
                () => setState(() => _monolithic = false),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'جاسئ مستقل (مونوليث)',
                _monolithic,
                () => setState(() => _monolithic = true),
              ),
            ],
          ),
          if (_monolithic)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'المونوليث يفرض قاعدة مثبتة، فالنوع «مثبت» — '
                'اختيار نوع تاني بيخرج من نظام المونوليث.',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'النوع',
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                '٣ مفاصل',
                typeUsed == HallFrameType.threeHinged,
                () => setState(() {
                  _type = HallFrameType.threeHinged;
                  _monolithic = false;
                }),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                '٢ مفصلي',
                typeUsed == HallFrameType.twoHinged,
                () => setState(() {
                  _type = HallFrameType.twoHinged;
                  _monolithic = false;
                }),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'مثبت',
                typeUsed == HallFrameType.fixed,
                () => setState(() => _type = HallFrameType.fixed),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _pick(
                p,
                'أفقي',
                !_inclined,
                () => setState(() => _inclined = false),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'مايل',
                _inclined,
                () => setState(() => _inclined = true),
              ),
            ],
          ),
          if (_inclined) ...[
            _slider(
              p,
              'ارتفاع القمة',
              _riseM,
              0.5,
              8,
              'م',
              (v) => setState(() => _riseM = v),
            ),
            Text(
              'البحر المايل L\u2032 = ${g.inclinedSpanM.toStringAsFixed(2)} م، والنسبة بتتطبق عليه '
              'لا على البحر الأفقي (محاضرة 8 ص 7)',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
          _slider(
            p,
            'البحر',
            _spanM,
            12,
            30,
            'م',
            (v) => setState(() {
              _spanM = v;
              _beamDepthMm = null;
              _columnDepthMm = null;
            }),
          ),
          _slider(
            p,
            'ارتفاع العمود',
            _heightM,
            4,
            14,
            'م',
            (v) => setState(() => _heightM = v),
          ),
          _slider(
            p,
            'بحرية الكمرات الثانوية',
            _secondarySpacingM,
            2,
            6,
            'م',
            (v) => setState(() => _secondarySpacingM = v),
          ),
        ]),
        if (conflict != null)
          _card(p, [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(color: p.warning),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اختيار يخالف التربة/البحر',
                    style: TextStyle(
                      color: p.warning,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    conflict.message,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 10.5,
                      height: 1.45,
                    ),
                  ),
                  Text(
                    'المصدر: ${conflict.source}',
                    style: TextStyle(color: p.textSecondary, fontSize: 9.5),
                  ),
                ],
              ),
            ),
          ]),
        _card(p, [
          Text(
            'العمق من البحر',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'النسبة ${depth.ratio} (${depth.source}) على ${g.ratioSpanM.toStringAsFixed(2)} م: '
            'العمق من \u2066${depth.shallowestMm.round()}\u2069 إلى '
            '\u2066${depth.deepestMm.round()}\u2069 مم.',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(p, 'عمق الكمرة المختار', '${beamMm.round()} مم'),
              _chip(p, 'عمق العمود المختار', '${colMm.round()} مم'),
              _chip(p, 'الحمل على الكمرة', '${fmt(_loadKNm)} kN/m'),
              _chip(
                p,
                'من مساحة',
                '${fmt(_arealKNm2)} kN/m\u00B2 × ${_secondarySpacingM.toStringAsFixed(1)} م',
              ),
            ],
          ),
          _slider(
            p,
            'عمق الكمرة',
            beamMm,
            depth.shallowestMm * 0.8,
            depth.deepestMm * 1.2,
            'مم',
            (v) => setState(() {
              _beamDepthMm = v;
              _columnDepthMm = null;
            }),
          ),
          if (beamMm < depth.shallowestMm - 0.5)
            Text(
              'العمق المختار أقل من حد النسبة بـ'
              '\u2066${(depth.shallowestMm - beamMm).round()}\u2069 مم — '
              'مثال المحاضرة ص 34 نفسه أخذ 1.40 م بدل 1.43 م، أي أقل من النسبة بـ28.6 مم.',
              style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
            ),
        ]),
        _card(p, [
          Text(
            'الوصلة بين الكمرة والعمود',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            joint.verdict,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
          Text(
            'المصدر: ${joint.source}',
            style: TextStyle(color: p.textSecondary, fontSize: 9.5),
          ),
          if (joint.options.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final o in joint.options)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $o',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
          ],
          _slider(
            p,
            'عمق العمود',
            colMm,
            250,
            1200,
            'مم',
            (v) => setState(() => _columnDepthMm = v),
          ),
        ]),
        _card(p, [
          Text(
            'التحليل',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(p, 'الرأسي عند القاعدة V', '${fmt(result.vKN)} kN'),
              _chip(p, 'الدفع الأفقي H', '${fmt(result.hKN)} kN'),
              _chip(p, 'عزم الوصلة', '${fmt(result.mEaveKNm)} kN·m'),
              _chip(p, 'عزم القمة', '${fmt(result.mCrownKNm)} kN·m'),
              _chip(p, 'أقصى عزم في الكمرة', '${fmt(result.mBeamMaxKNm)} kN·m'),
              _chip(p, 'عزم القاعدة', '${fmt(result.mBaseKNm)} kN·m'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${result.method} — ${result.source}',
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
          Text(
            'باقي الاتزان \u2066${fmt(result.residual)}\u2069 · '
            'الحمل الكلي \u2066${fmt(_loadKNm * _spanM)}\u2069 kN · '
            '\u2066ΣV = ${fmt(result.vKN * 2)}\u2069 kN',
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
        ]),
        _card(p, [
          Text(
            'القوى الداخلية لكل عضو',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _cell(p, 'العضو', head: true),
              _cell(p, 'N', head: true),
              _cell(p, 'Q', head: true),
              _cell(p, 'M', head: true),
            ],
          ),
          for (final m in result.members)
            Row(
              children: [
                _cell(p, m.label),
                _cell(p, fmt(m.nMax)),
                _cell(p, fmt(m.qMax)),
                _cell(p, fmt(m.mMax)),
              ],
            ),
          const SizedBox(height: 6),
          Text(
            'العضو بيتصمم على M و N مع بعض (محاضرة 8 ص 14)، مش على العزم لوحده: '
            'عمود \u2066${colMm.round()}\u2069 مم بعزم \u2066${fmt(result.mEaveKNm)}\u2069 kN·m '
            'وقوة محورية \u2066${fmt(result.vKN)}\u2069 kN غير عمود بنفس العزم من غير قوة.',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
        ]),
        if (_monolithic)
          _card(p, [
            Text(
              'وصلة مونوليث — تصميم الوصلات (clause 6-6-2)',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'الاستشهاد برقم صفحة الـPDF (مؤكد) مش الصفحة المطبوعة: '
              'clause 6-6-2 — PDF p. 256 · Table 6-15 — PDF p. 258 · Eq 6-58 — PDF p. 257 · '
              'Eq 6-63a/b — PDF p. 282 · Eq 6-64 — PDF p. 283 · Table 4-9 — PDF p. 133.',
              style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  'نوع الوصلة',
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  'نوع I',
                  _jointType == JointType.type1,
                  () => setState(() => _jointType = JointType.type1),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  'نوع II (زلازل)',
                  _jointType == JointType.type2,
                  () => setState(() => _jointType = JointType.type2),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'العمود',
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  'مستمر',
                  _jointPosition == JointColumnPosition.continuous,
                  () => setState(
                    () => _jointPosition = JointColumnPosition.continuous,
                  ),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  'منتهي (سطح)',
                  _jointPosition == JointColumnPosition.terminating,
                  () => setState(
                    () => _jointPosition = JointColumnPosition.terminating,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'الحصر',
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  '٤ أوجه',
                  _confinement == JointConfinement.fourFaces,
                  () =>
                      setState(() => _confinement = JointConfinement.fourFaces),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  '٣ أوجه',
                  _confinement == JointConfinement.threeFaces,
                  () => setState(
                    () => _confinement = JointConfinement.threeFaces,
                  ),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  'غير ذلك',
                  _confinement == JointConfinement.other,
                  () => setState(() => _confinement = JointConfinement.other),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(
                  p,
                  'λ (${_jointType == JointType.type1 ? 'نوع I' : 'نوع II (زلازل)'})',
                  fmt(lambda),
                ),
                _chip(p, 'kj (Table 6-15)', fmt(kjUsed)),
                _chip(p, 'Aj', '${(area.ajMm2 / 1e6).toStringAsFixed(3)} m²'),
                _chip(p, 'عرض الوصلة الفعال', '${area.widthMm.round()} مم'),
                _chip(p, 'عمق الوصلة', '${area.depthMm.round()} مم'),
                _chip(
                  p,
                  'Q_beam (قص الإطار المرن)',
                  demand.qBeamKN == null ? '—' : '${fmt(demand.qBeamKN!)} kN',
                ),
                _chip(
                  p,
                  'سعة القص',
                  check == null ? '—' : '${fmt(check.capacityKN)} kN',
                ),
                _chip(
                  p,
                  'استغلال على Q_beam',
                  check == null ? '—' : fmt(check.utilisation),
                ),
                _chip(
                  p,
                  'Q_ujh (حديد الوصلة)',
                  qujh.qUjhKN == null ? '—' : '${fmt(qujh.qUjhKN!)} kN',
                ),
                _chip(
                  p,
                  'A_s عند الوش (provided)',
                  '${fmt(asProvidedMm2)} مم²${faceBars.count > 0 ? ' (${faceBars.label})' : ''}',
                ),
              ],
            ),
            const SizedBox(height: 4),
            EqText(
              Eq(
                symbol: 'confinement',
                formula: 'A_beam / A_joint',
                subst:
                    '${(_beamWidthMm * beamMm).round()} / ${(colMm * colMm).round()}',
                result: (confCheck.ratio * 100).toStringAsFixed(1),
                unit: '%',
                source: 'نسبة تغطية وجه الوصلة بالكمرة — حد الحصر ٧٥٪',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            EqText(
              Eq.lookup(
                symbol: 'k_j',
                table: 'Table 6-15',
                conditions:
                    '${_jointType == JointType.type1 ? 'نوع I' : 'نوع II'} · '
                    '${_confinement == JointConfinement.fourFaces
                        ? '٤ أوجه'
                        : _confinement == JointConfinement.threeFaces
                        ? '٣ أوجه'
                        : 'غير ذلك'} · '
                    '${_jointPosition == JointColumnPosition.continuous ? 'مستمر' : 'غير مستمر'}',
                result: fmt(kjUsed),
                source:
                    '${confCheck.ok ? 'الوصلة محصورة' : 'الوصلة غير محصورة'} — جدول الكود، صفحة ٢٥٨',
              ),
              textColor: confCheck.ok ? p.textPrimary : p.warning,
              subtleColor: p.textSecondary,
            ),
            EqText(
              Eq(
                symbol: 'λ',
                formula:
                    'lambda (type ${_jointType == JointType.type1 ? 'I' : 'II'})',
                subst: '',
                result: fmt(lambda),
                source: 'نوع الوصلة — البند السادس، صفحة ٢٥٦',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              'لو الكمرة كانت حاصرة، معامل kj بيزيد، والنسبة بتتغير مع مقاس العمود — '
              'الشرط لكل وصلة مش حكم عام.',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10,
                height: 1.45,
              ),
            ),
            EqText(
              Eq(
                symbol: 's5',
                formula: 'MIN(8·phi_long, 24·phi_tie, b_min/2, 150)',
                subst:
                    'MIN(8×${stirrups.phiLongMm.round()}, 24×${stirrups.phiTieMm.round()}, '
                    '${(stirrups.bMinMm / 2).toStringAsFixed(1)}, 150)',
                result: '${stirrups.s5Mm.round()}',
                unit: 'mm',
                source:
                    'يحكم ${stirrups.governing} — كانات المنطقة الحرجة، صفحة ٢٨٢',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              'شرط إضافي: ٣ أسياخ طولية على الأقل في كل وجه من أوجه العمود — صفحة ٢٨٢.',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            EqText(
              Eq(
                symbol: 'base',
                formula: 's·y1·(f_cu/γ_c)/(f_yst/γ_s)',
                subst:
                    '${aSt.sMm}×${aSt.y1Mm.toStringAsFixed(1)}×(30/1.5)/(400/1.15)',
                result: aSt.base.toStringAsFixed(1),
                unit: 'mm²',
                source: 'الحد الأساسي قبل المعاملات',
              ),
              textColor: p.textSecondary,
              subtleColor: p.textSecondary,
            ),
            EqText(
              Eq(
                symbol: 'A_st',
                formula: 'max(0.313·base·(A_g/A_k − 1), 0.1·base)',
                subst:
                    'max(0.313×${aSt.base.toStringAsFixed(1)}×'
                    '(${(aSt.agMm2 / aSt.akMm2).toStringAsFixed(3)} − 1), '
                    '0.1×${aSt.base.toStringAsFixed(1)})',
                result: fmt(aSt.requiredMm2),
                unit: 'mm²',
                source:
                    'يحكم ${aSt.governing} — معادلة كانتات الوصلة، صفحة ٢٨٢',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              'A_st المتاح = $branches أفرع φ${tieDiaMm.round()} = ${fmt(aStProvidedMm2)} مم²'
              '${aStShort ? ' — ناقص ${fmt(aSt.requiredMm2 - aStProvidedMm2)} مم²' : ' — كافي'}',
              style: TextStyle(
                color: aStShort ? p.warning : p.textPrimary,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
            if (aStShort && aStProposal.simplest != null)
              Text(
                'المقترح: ${aStProposal.simplest!.legs} أفرع φ${aStProposal.simplest!.phiMm.round()} '
                '= ${fmt(aStProposal.simplest!.areaMm2)} مم²'
                '${aStProposal.smallest != null && aStProposal.smallest!.areaMm2 < aStProposal.simplest!.areaMm2 - 0.01 ? ' (أو ${aStProposal.smallest!.legs} أفرع φ${aStProposal.smallest!.phiMm.round()} = ${fmt(aStProposal.smallest!.areaMm2)} مم² — أقل مساحة كافية)' : ''} '
                '— بدل $branches أفرع φ${tieDiaMm.round()} (${fmt(aStProvidedMm2)} مم²)',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 10.5,
                  height: 1.45,
                ),
              ),
            EqText(
              Eq(
                symbol: 'l_dh',
                formula: '0.20·(f_y/γ_s)/√(f_cu/γ_c)·φ',
                subst:
                    '0.20×(${hook.fyMPa}/1.15)/√(${hook.fcuMPa}/1.5)×${hook.phiMm}',
                result: fmt(hook.ldhMm),
                unit: 'mm',
                source:
                    'امتداد رأسي لا يقل عن ١٢φ — معادلة خطاف الكمرة، صفحة ٢٨٣',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            if (qujh.blocked != null)
              Text(
                'Q_ujh: TODO(api) — ${qujh.blocked} (${qujh.source})',
                style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EqText(
                    Eq(
                      symbol: 'A_s,face',
                      formula: 'max(A_s,top, A_s,bottom)',
                      subst:
                          'max(${fmt(asFaceTopMm2)}, ${fmt(asFaceBottomMm2)})',
                      result: fmt(math.max(asFaceTopMm2, asFaceBottomMm2)),
                      unit: 'mm²',
                      source: 'من محرك الكمرة عند وش العمود، مش حساب جديد',
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                  Text(
                    faceBars.count > 0
                        ? 'المتاح من محرك الكمرة، والكود بياخد الموضوع.'
                        : 'مفيش تركيبة أسياخ مختارة، فحديد الوصلة حد أدنى.',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 10,
                      height: 1.45,
                    ),
                  ),
                  EqText(
                    Eq(
                      symbol: 'Q_ujh',
                      formula: 'A_s·λ·f_y/γ_s − Q_uCol',
                      subst:
                          '${fmt(asProvidedMm2)}×${fmt(lambda)}×400/1.15/1000 − ${fmt(_qucolKN)}',
                      result: fmt(qujh.qUjhKN!),
                      unit: 'kN',
                      source: 'معادلة حديد الوصلة، صفحة ٢٥٧',
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                    fontSize: 10.5,
                  ),
                ],
              ),
            const SizedBox(height: 6),
            EqText(
              Eq(
                symbol: 'A_j',
                formula: 'b_j·c2',
                subst: '${area.widthMm.round()}×${area.depthMm.round()}',
                result: '${area.ajMm2.round()}',
                unit: 'mm²',
                source: 'محكوم بـ ${area.governing} — ${area.source}',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            EqText(
              Eq(
                symbol: 'b_j',
                formula: 'min(b + c2, b + 2x)',
                subst:
                    'min(${(_beamWidthMm + colMm).round()}, '
                    '${(_beamWidthMm + 2 * ((colMm - _beamWidthMm) / 2)).round()})',
                result: '${area.widthMm.round()}',
                unit: 'mm',
                source: 'الأصغر من الاثنين — ${area.source}',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            if (demand.blocked != null)
              Text(
                demand.blocked!,
                style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EqText(
                    Eq(
                      symbol: 'M1',
                      formula: 'M_beam at column face',
                      subst: '',
                      result: fmt(monolithicResult.mEaveKNm.abs()),
                      unit: 'kN·m',
                      source: 'عزم الكمرة عند وش العمود من تحليل الإطار',
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                  Text(
                    'العزم على الوش المقابل صفر — وصلة القاعة فيها كمرة واحدة.',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 10,
                      height: 1.45,
                    ),
                  ),
                  EqText(
                    Eq(
                      symbol: 'Q_beam',
                      formula: 'λ·(|M1|+|M2|)/(0.9·b) − Q_uCol',
                      subst:
                          '${fmt(lambda)}·(${fmt(monolithicResult.mEaveKNm.abs())}+0.00)/'
                          '${fmt(beamMm * 0.9 / 1000)} − ${fmt(_qucolKN)}',
                      result: fmt(demand.qBeamKN!),
                      unit: 'kN',
                      source: 'قص الإطار المرن، مش Q_ujh — ${demand.source}',
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                  EqText(
                    Eq(
                      symbol: 'Q_ujmax',
                      formula: 'k_j·A_j·√(f_cu/γ_c)',
                      subst:
                          '${fmt(kjUsed)}·${area.ajMm2.toStringAsFixed(0)}·√(30/1.5)',
                      result: check == null ? '—' : fmt(check.capacityKN),
                      unit: 'kN',
                      source: check?.source ?? '',
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                ],
              ),
            if (check != null && qujh.qUjhKN != null)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (qujhPass ? p.brand : p.warning).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(color: qujhPass ? p.brand : p.warning),
                ),
                child: Text(
                  'فحص الكود: Q_ujh ${fmt(qujh.qUjhKN!)} kN '
                  '${qujhPass ? '≤' : '>'} Q_ujmax ${fmt(check.capacityKN)} kN '
                  '(استغلال ${qujhUtil == null ? '—' : fmt(qujhUtil)}) — '
                  '${qujhPass ? 'الوصلة تجتاز' : 'الوصلة ما تجتازش: لازم تكبير العمود أو تقليل حديد الكمرة'} '
                  '(${qujh.source} · ${check.source})',
                  style: TextStyle(
                    color: qujhPass ? p.textPrimary : p.warning,
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                ),
              ),
            if (check != null)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (check.pass ? p.brand : p.warning).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(color: check.pass ? p.brand : p.warning),
                ),
                child: Text(
                  !check.pass
                      ? 'على القص المرن: Q_beam ${fmt(demand.qBeamKN!)} أكبر من '
                            '${fmt(check.capacityKN)} kN — لازم تكبير العمود أو تقليل العزم، '
                            'والوصلة لا تُعتمد (${check.source})'
                      : check.utilisation < 0.5
                      ? 'القص المرن (Q_beam): ${fmt(demand.qBeamKN!)} من سعة '
                            '${fmt(check.capacityKN)} kN (استغلال ${fmt(check.utilisation)}) — '
                            'ده مؤشر على القص المرن مش فحص الكود — '
                            'الفحص المعتمد فوق هو Q_ujh مقابل Q_ujmax (${check.source})'
                      : 'على القص المرن: Q_beam ${fmt(demand.qBeamKN!)} ≤ '
                            '${fmt(check.capacityKN)} kN باستغلال ${fmt(check.utilisation)} '
                            '(${check.source})',
                  style: TextStyle(
                    color: !check.pass ? p.warning : p.textPrimary,
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                ),
              ),
            _slider(
              p,
              'عرض الكمرة',
              _beamWidthMm,
              200,
              600,
              'مم',
              (v) => setState(() => _beamWidthMm = v),
            ),
            _slider(
              p,
              'Qucol (قص العمود)',
              _qucolKN,
              0,
              400,
              'kN',
              (v) => setState(() => _qucolKN = v),
            ),
            const SizedBox(height: 4),
            // The project's own grades: the board refuses before this point
            // when the project has not entered them, so this line can only
            // print grades the project actually holds.
            Text(
              'التفصيلة على درجات المشروع: fcu ${fcuMpa.toStringAsFixed(0)} '
              'و fy ${fyMpa.toStringAsFixed(0)}',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 500,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(color: p.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.control),
                child: CustomPaint(
                  painter: JointDetailPainter(
                    beamDepthMm: beamMm,
                    beamWidthMm: _beamWidthMm,
                    columnDepthMm: colMm,
                    ldMm: ld.ldMm ?? 0,
                    straightOk: continuity?.straightOk ?? true,
                    stirrupMm: stirrups.s5Mm,
                    ldhMm: hook.ldhMm,
                    colors: InfluenceColors(
                      p.textPrimary,
                      p.textSecondary,
                      p.accent,
                      p.warning,
                      palette: p,
                    ),
                    background: p.surface,
                  ),
                ),
              ),
            ),
            EqText(
              Eq.lookup(
                symbol: 'Ld',
                table: 'Table 4-9',
                conditions: ld.basis,
                result: ld.ldMm == null ? '—' : '${ld.ldMm!.round()}',
                unit: 'mm',
                source:
                    'جدول الكود، صفحة ١٣٣${continuity == null ? '' : ' · ${continuity.note}'}',
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            if (continuity != null && !continuity.straightOk)
              Text(
                'REVIEW: الخطاف ناتج عن افتراض «المتاح = نصف عمق العمود»، '
                'والفراغ الرأسي الحقيقي في كمرة ${beamMm.round()} مم أكبر من Ld — '
                'الافتراض محتاج قرار: هل التماسك رأسي جوه الكمرة (يبقى على استقامة) '
                'ولا أفقي بعد محور العمود (يبقى خطاف)؟',
                style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
              ),
          ]),
        _card(p, [
          Text(
            'المفصل الحقيقي',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'فراغ \u2066${hinge.gapMm.round()}\u2069 مم · '
            'x = \u2066${hinge.xMm.round()}\u2069 مم · '
            'e = \u2066${hinge.eMm.round()}\u2069 مم — ${hinge.source}',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
        ]),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: p.warning),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'طريقة إجهادات مسموحة — من المحاضرة، مش مستخدمة في التصميم',
                style: TextStyle(
                  color: p.warning,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'المحاضرة تعطي إجهادات مسموحة للحديد 0.60 fy للضغط والقص (محاضرة 8 ص 31). '
                'التصميم في البرنامج بالقوة التصميمية (الكود المصري 203)، فالرقم ده للقراءة فقط '
                'ولا يدخل في أي حساب تصميم.',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _slider(
    Palette p,
    String label,
    double value,
    double min,
    double max,
    String unit,
    void Function(double) onChanged,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: TextStyle(color: p.textSecondary, fontSize: 10.5),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: (v) => onChanged(v),
          ),
        ),
        Text(
          '${unit == 'مم' ? value.round() : fmt(value)} $unit',
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _cell(Palette p, String text, {bool head = false}) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: head ? p.textSecondary : p.textPrimary,
          fontSize: head ? 10 : 11,
          fontWeight: head ? FontWeight.w600 : FontWeight.w700,
          fontFeatures: Type.tabular,
        ),
      ),
    ),
  );

  Widget _chip(Palette p, String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: p.surfaceAlt,
      borderRadius: BorderRadius.circular(Radii.control),
      border: Border.all(color: p.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.textSecondary, fontSize: 10)),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: Type.tabular,
          ),
        ),
      ],
    ),
  );

  Widget _pick(Palette p, String label, bool on, VoidCallback tap) =>
      GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: on ? p.brand : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: on ? p.brand : p.textSecondary.withValues(alpha: 0.35),
              width: on ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: on ? Colors.white : p.textSecondary,
              fontSize: 11,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );

  Widget _card(Palette p, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: p.surface,
      borderRadius: BorderRadius.circular(Radii.card),
      border: Border.all(color: p.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// What the board shows when the project has not entered its grades: the
/// sentence, and no numbers. The detail is drawn from the project's own fcu and
/// fy, and a board that filled them in would print another building's section.
class _MissingGrades extends StatelessWidget {
  const _MissingGrades({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'التفصيلة محتاجة fcu و fy من المشروع',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 13,
            height: 1.5,
            color: palette.textSecondary,
          ),
        ),
      ),
    );
  }
}
