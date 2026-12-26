/// شاشة إطار القاعة: النوع من التربة، والعمق من النسبة، والوصلة من الجساءة،
/// وكل رقم مكتوب جنبه صفحته في المحاضرة.
library;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../bar_schedule.dart';
import '../beam_engine.dart';
import '../design/system/tokens.dart';
import '../l10n.dart';
import 'equation.dart';
import 'development_length.dart';
import 'frame_system.dart';
import 'hall_frame.dart';
import 'hall_frame_elevation.dart';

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
      position: pickText('علوي عند وش العمود', 'top, at the column face'),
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
            tr('Hall frame - the type from the soil, the depth from the ratio'),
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
                tr('Soil'),
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                tr('weak (clay)'),
                _soil == FrameSoil.weak,
                () => setState(() => _soil = FrameSoil.weak),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('no data'),
                _soil == FrameSoil.none,
                () => setState(() => _soil = FrameSoil.none),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('stiff'),
                _soil == FrameSoil.hard,
                () => setState(() => _soil = FrameSoil.hard),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            trf(
              'The lecture picks for {0} and a span of {1} m: {2} - {3} ({4})',
              [
                soilLabel(_soil),
                _spanM.toStringAsFixed(1),
                typeLabel(suggest.type),
                suggest.reason,
                suggest.source,
              ],
            ),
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
                tr('System'),
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                tr('ordinary frame'),
                !_monolithic,
                () => setState(() => _monolithic = false),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('independent rigid frame (monolithic)'),
                _monolithic,
                () => setState(() => _monolithic = true),
              ),
            ],
          ),
          if (_monolithic)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr(
                  'Monolithic forces a fixed base, so the type is "fixed" - '
                  'choosing another type leaves the monolithic system.',
                ),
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
                tr('Type'),
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                tr('three-hinged'),
                typeUsed == HallFrameType.threeHinged,
                () => setState(() {
                  _type = HallFrameType.threeHinged;
                  _monolithic = false;
                }),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('two-hinged'),
                typeUsed == HallFrameType.twoHinged,
                () => setState(() {
                  _type = HallFrameType.twoHinged;
                  _monolithic = false;
                }),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('fixed'),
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
                tr('level'),
                !_inclined,
                () => setState(() => _inclined = false),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                tr('sloping'),
                _inclined,
                () => setState(() => _inclined = true),
              ),
            ],
          ),
          if (_inclined) ...[
            _slider(
              p,
              tr('Apex height'),
              _riseM,
              0.5,
              8,
              tr('m'),
              (v) => setState(() => _riseM = v),
            ),
            Text(
              trf(
                'The sloping span L\u2032 = {0} m, and the ratio applies to it, '
                'not to the level span (lecture 8, p 7)',
                [g.inclinedSpanM.toStringAsFixed(2)],
              ),
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
          _slider(
            p,
            tr('Span'),
            _spanM,
            12,
            30,
            tr('m'),
            (v) => setState(() {
              _spanM = v;
              _beamDepthMm = null;
              _columnDepthMm = null;
            }),
          ),
          _slider(
            p,
            tr('Column height'),
            _heightM,
            4,
            14,
            tr('m'),
            (v) => setState(() => _heightM = v),
          ),
          _slider(
            p,
            tr('Secondary-beam bay'),
            _secondarySpacingM,
            2,
            6,
            tr('m'),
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
                    tr('A choice that goes against the soil/span'),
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
                    trf('Source: {0}', [conflict.source]),
                    style: TextStyle(color: p.textSecondary, fontSize: 9.5),
                  ),
                ],
              ),
            ),
          ]),
        _card(p, [
          Text(
            tr('The depth from the span'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trf(
              'The ratio {0} ({1}) on {2} m: the depth runs from \u2066{3}\u2069 '
              'to \u2066{4}\u2069 mm.',
              [
                depth.ratio,
                depth.source,
                g.ratioSpanM.toStringAsFixed(2),
                '${depth.shallowestMm.round()}',
                '${depth.deepestMm.round()}',
              ],
            ),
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
              _chip(
                p,
                tr('Chosen beam depth'),
                trf('{0} mm', ['${beamMm.round()}']),
              ),
              _chip(
                p,
                tr('Chosen column depth'),
                trf('{0} mm', ['${colMm.round()}']),
              ),
              _chip(p, tr('Load on the beam'), '${fmt(_loadKNm)} kN/m'),
              _chip(
                p,
                tr('from the area'),
                trf('{0} kN/m\u00B2 × {1} m', [
                  fmt(_arealKNm2),
                  _secondarySpacingM.toStringAsFixed(1),
                ]),
              ),
            ],
          ),
          _slider(
            p,
            tr('Beam depth'),
            beamMm,
            depth.shallowestMm * 0.8,
            depth.deepestMm * 1.2,
            tr('mm'),
            (v) => setState(() {
              _beamDepthMm = v;
              _columnDepthMm = null;
            }),
          ),
          if (beamMm < depth.shallowestMm - 0.5)
            Text(
              trf(
                'The chosen depth is below the ratio\'s limit by \u2066{0}\u2069 '
                'mm - the lecture\'s own example on p 34 took 1.40 m instead of '
                '1.43 m, 28.6 mm below the ratio.',
                ['${(depth.shallowestMm - beamMm).round()}'],
              ),
              style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
            ),
        ]),
        _card(p, [
          Text(
            tr('The beam-to-column connection'),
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
            trf('Source: {0}', [joint.source]),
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
            tr('Column depth'),
            colMm,
            250,
            1200,
            tr('mm'),
            (v) => setState(() => _columnDepthMm = v),
          ),
        ]),
        _card(p, [
          Text(
            tr('The analysis'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          // الإطار اللي الأرقام دي بتاعته، في نفس الكارت: المفصل عند القمة،
          // والقواعد زي ما هي ماسكة، والدفع والرد فعل، وعزم القمة.
          HallFrameElevation(
            geometry: g,
            result: result,
            loadKNm: _loadKNm,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(p, tr('Vertical at the base V'), '${fmt(result.vKN)} kN'),
              _chip(p, tr('Horizontal thrust H'), '${fmt(result.hKN)} kN'),
              _chip(p, tr('Connection moment'), '${fmt(result.mEaveKNm)} kN·m'),
              _chip(p, tr('Crown moment'), '${fmt(result.mCrownKNm)} kN·m'),
              _chip(
                p,
                tr('Largest moment in the beam'),
                '${fmt(result.mBeamMaxKNm)} kN·m',
              ),
              _chip(p, tr('Base moment'), '${fmt(result.mBaseKNm)} kN·m'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            trf('{0} - {1}', [result.method, result.source]),
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
          Text(
            trf(
              'Equilibrium residual \u2066{0}\u2069 · total load \u2066{1}\u2069 '
              'kN · \u2066ΣV = {2}\u2069 kN',
              [
                fmt(result.residual),
                fmt(_loadKNm * _spanM),
                fmt(result.vKN * 2),
              ],
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
        ]),
        _card(p, [
          Text(
            tr('The internal forces in every member'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _cell(p, tr('Member'), head: true),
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
            trf(
              'The member is designed for M and N together (lecture 8, p 14), '
              'not for the moment alone: a column \u2066{0}\u2069 mm with a '
              'moment \u2066{1}\u2069 kN·m and an axial force \u2066{2}\u2069 kN '
              'is not a column with the same moment and no force.',
              ['${colMm.round()}', fmt(result.mEaveKNm), fmt(result.vKN)],
            ),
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
              tr('A monolithic connection - connection design (clause 6-6-2)'),
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'The page cited is the PDF page (confirmed), not the printed '
                'page: clause 6-6-2 - PDF p. 256 · Table 6-15 - PDF p. 258 · '
                'Eq 6-58 - PDF p. 257 · Eq 6-63a/b - PDF p. 282 · Eq 6-64 - '
                'PDF p. 283 · Table 4-9 - PDF p. 133.',
              ),
              style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  tr('Connection type'),
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('type I'),
                  _jointType == JointType.type1,
                  () => setState(() => _jointType = JointType.type1),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('type II (seismic)'),
                  _jointType == JointType.type2,
                  () => setState(() => _jointType = JointType.type2),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  tr('The column'),
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('continuous'),
                  _jointPosition == JointColumnPosition.continuous,
                  () => setState(
                    () => _jointPosition = JointColumnPosition.continuous,
                  ),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('end (roof)'),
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
                  tr('Confinement'),
                  style: TextStyle(color: p.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('four faces'),
                  _confinement == JointConfinement.fourFaces,
                  () =>
                      setState(() => _confinement = JointConfinement.fourFaces),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('three faces'),
                  _confinement == JointConfinement.threeFaces,
                  () => setState(
                    () => _confinement = JointConfinement.threeFaces,
                  ),
                ),
                const SizedBox(width: 6),
                _pick(
                  p,
                  tr('other'),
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
                  trf('λ ({0})', [
                    _jointType == JointType.type1
                        ? tr('type I')
                        : tr('type II (seismic)'),
                  ]),
                  fmt(lambda),
                ),
                _chip(p, 'kj (Table 6-15)', fmt(kjUsed)),
                _chip(p, 'Aj', '${(area.ajMm2 / 1e6).toStringAsFixed(3)} m²'),
                _chip(
                  p,
                  tr('Effective connection width'),
                  trf('{0} mm', ['${area.widthMm.round()}']),
                ),
                _chip(
                  p,
                  tr('Connection depth'),
                  trf('{0} mm', ['${area.depthMm.round()}']),
                ),
                _chip(
                  p,
                  tr('Q_beam (the elastic frame shear)'),
                  demand.qBeamKN == null ? '—' : '${fmt(demand.qBeamKN!)} kN',
                ),
                _chip(
                  p,
                  tr('Shear capacity'),
                  check == null ? '—' : '${fmt(check.capacityKN)} kN',
                ),
                _chip(
                  p,
                  tr('Utilisation on Q_beam'),
                  check == null ? '—' : fmt(check.utilisation),
                ),
                _chip(
                  p,
                  tr('Q_ujh (the connection steel)'),
                  qujh.qUjhKN == null ? '—' : '${fmt(qujh.qUjhKN!)} kN',
                ),
                _chip(
                  p,
                  tr('A_s at the face (provided)'),
                  trf('{0} mm²{1}', [
                    fmt(asProvidedMm2),
                    faceBars.count > 0 ? ' (${faceBars.label})' : '',
                  ]),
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
                source: tr(
                  'Beam cover of the connection face - the confinement limit is 75%',
                ),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            EqText(
              Eq.lookup(
                symbol: 'k_j',
                table: 'Table 6-15',
                conditions:
                    '${_jointType == JointType.type1 ? tr('type I') : tr('type II')} · '
                    '${_confinement == JointConfinement.fourFaces
                        ? tr('four faces')
                        : _confinement == JointConfinement.threeFaces
                        ? tr('three faces')
                        : tr('other')} · '
                    '${_jointPosition == JointColumnPosition.continuous ? tr('continuous') : tr('not continuous')}',
                result: fmt(kjUsed),
                source: trf('{0} - the code table, page 258', [
                  confCheck.ok
                      ? tr('the connection is confined')
                      : tr('the connection is not confined'),
                ]),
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
                source: tr('the connection type - clause six, page 256'),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              tr(
                'If the beam were confining, the coefficient kj rises and the '
                'ratio changes with the column size - the condition is for each '
                'connection, not a general rule.',
              ),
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
                source: trf(
                  '{0} governs - the critical-region ties, page 282',
                  [stirrups.governing],
                ),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              tr(
                'An added condition: at least three longitudinal bars on every '
                'face of the column - page 282.',
              ),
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
                source: tr('the base value before the coefficients'),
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
                source: trf(
                  '{0} governs - the connection tie equation, page 282',
                  [aSt.governing],
                ),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            Text(
              trf('A_st provided = {0} branches φ{1} = {2} mm²{3}', [
                '$branches',
                '${tieDiaMm.round()}',
                fmt(aStProvidedMm2),
                aStShort
                    ? trf(' - short by {0} mm²', [
                        fmt(aSt.requiredMm2 - aStProvidedMm2),
                      ])
                    : tr(' - enough'),
              ]),
              style: TextStyle(
                color: aStShort ? p.warning : p.textPrimary,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
            if (aStShort && aStProposal.simplest != null)
              Text(
                trf(
                  'Suggested: {0} branches φ{1} = {2} mm²{3} - instead of '
                  '{4} branches φ{5} ({6} mm²)',
                  [
                    '${aStProposal.simplest!.legs}',
                    '${aStProposal.simplest!.phiMm.round()}',
                    fmt(aStProposal.simplest!.areaMm2),
                    aStProposal.smallest != null &&
                            aStProposal.smallest!.areaMm2 <
                                aStProposal.simplest!.areaMm2 - 0.01
                        ? trf(
                            ' (or {0} branches φ{1} = {2} mm² - the smallest area '
                            'that is enough)',
                            [
                              '${aStProposal.smallest!.legs}',
                              '${aStProposal.smallest!.phiMm.round()}',
                              fmt(aStProposal.smallest!.areaMm2),
                            ],
                          )
                        : '',
                    '$branches',
                    '${tieDiaMm.round()}',
                    fmt(aStProvidedMm2),
                  ],
                ),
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
                source: tr(
                  'a vertical extension of not less than 12φ - the beam hook '
                  'equation, page 283',
                ),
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
                      source: tr(
                        'from the beam engine at the column face, not a new '
                        'calculation',
                      ),
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                  Text(
                    faceBars.count > 0
                        ? tr(
                            'The provided area comes from the beam engine, and '
                            'the code takes it on from there.',
                          )
                        : tr(
                            'No bar combination is chosen, so the connection '
                            'steel is the minimum.',
                          ),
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
                      source: tr('the connection steel equation, page 257'),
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
                source: trf('governed by {0} - {1}', [
                  area.governing,
                  area.source,
                ]),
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
                source: trf('the smaller of the two - {0}', [area.source]),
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
                      source: tr(
                        'the beam moment at the column face, from the frame '
                        'analysis',
                      ),
                    ),
                    textColor: p.textPrimary,
                    subtleColor: p.textSecondary,
                  ),
                  Text(
                    tr(
                      'The moment on the opposite face is zero - the hall '
                      'connection has one beam.',
                    ),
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
                      source: trf('the elastic frame shear, not Q_ujh - {0}', [
                        demand.source,
                      ]),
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
                  trf(
                    'Code check: Q_ujh {0} kN {1} Q_ujmax {2} kN '
                    '(utilisation {3}) - {4} ({5} · {6})',
                    [
                      fmt(qujh.qUjhKN!),
                      qujhPass ? '≤' : '>',
                      fmt(check.capacityKN),
                      qujhUtil == null ? '—' : fmt(qujhUtil),
                      qujhPass
                          ? tr('the connection passes')
                          : tr(
                              'the connection does not pass: the column has to '
                              'be enlarged or the beam steel reduced',
                            ),
                      qujh.source,
                      check.source,
                    ],
                  ),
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
                      ? trf(
                          'On the elastic shear: Q_beam {0} is more than {1} kN '
                          '- the column has to be enlarged or the moment '
                          'reduced, and the connection is not accepted ({2})',
                          [
                            fmt(demand.qBeamKN!),
                            fmt(check.capacityKN),
                            check.source,
                          ],
                        )
                      : check.utilisation < 0.5
                      ? trf(
                          'The elastic shear (Q_beam): {0} of a capacity of '
                          '{1} kN (utilisation {2}) - this is an indicator of '
                          'the elastic shear, not the code check - the check '
                          'that counts above is Q_ujh against Q_ujmax ({3})',
                          [
                            fmt(demand.qBeamKN!),
                            fmt(check.capacityKN),
                            fmt(check.utilisation),
                            check.source,
                          ],
                        )
                      : trf(
                          'On the elastic shear: Q_beam {0} ≤ {1} kN at a '
                          'utilisation of {2} ({3})',
                          [
                            fmt(demand.qBeamKN!),
                            fmt(check.capacityKN),
                            fmt(check.utilisation),
                            check.source,
                          ],
                        ),
                  style: TextStyle(
                    color: !check.pass ? p.warning : p.textPrimary,
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                ),
              ),
            _slider(
              p,
              tr('Beam width'),
              _beamWidthMm,
              200,
              600,
              tr('mm'),
              (v) => setState(() => _beamWidthMm = v),
            ),
            _slider(
              p,
              tr('Qucol (the column shear)'),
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
              trf(
                'The detail on the grades the project holds: fcu {0} and fy {1}',
                [fcuMpa.toStringAsFixed(0), fyMpa.toStringAsFixed(0)],
              ),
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
                source: trf('the code table, page 133{0}', [
                  continuity == null ? '' : ' · ${continuity.note}',
                ]),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
            if (continuity != null && !continuity.straightOk)
              Text(
                trf(
                  'REVIEW: the hook comes from the assumption "the available is '
                  'half the column depth", and the real vertical space in a '
                  '{0} mm beam is more than Ld - the assumption needs a '
                  'decision: is the bond vertical inside the beam (so it stays '
                  'straight), or horizontal past the column axis (so it is a '
                  'hook)?',
                  ['${beamMm.round()}'],
                ),
                style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
              ),
          ]),
        _card(p, [
          Text(
            tr('The real hinge'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trf(
              'gap \u2066{0}\u2069 mm · x = \u2066{1}\u2069 mm · '
              'e = \u2066{2}\u2069 mm - {3}',
              [
                '${hinge.gapMm.round()}',
                '${hinge.xMm.round()}',
                '${hinge.eMm.round()}',
                hinge.source,
              ],
            ),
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
                tr(
                  'An allowable-stress method - from the lecture, not used in the '
                  'design',
                ),
                style: TextStyle(
                  color: p.warning,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'The lecture gives allowable stresses for steel of 0.60 fy in '
                  'compression and shear (lecture 8, p 31). The design in the '
                  'app is by design strength (the Egyptian code 203), so this '
                  'number is for reading only and enters no design calculation.',
                ),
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
          '${unit == tr('mm') ? value.round() : fmt(value)} $unit',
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
          tr('The detail needs fcu and fy from the project'),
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
