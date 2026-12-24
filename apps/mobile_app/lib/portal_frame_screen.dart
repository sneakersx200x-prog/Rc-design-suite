// The standalone rigid frame on screen: one bay, one storey, monolithic.
//
// The screen asks for what the frame is made of and shows what it does with it.
// Every number under the drawing comes from lib/portal_frame_engine.dart, and
// that file names the clause each one stands on; nothing here computes.
//
// Two rules the screen keeps, because the numbers are load bearing:
//
//   - A field that is not a positive number stops the calculation and says so.
//     A typed 0 quietly replaced by a default would print a design for a frame
//     nobody entered, and the reader would never know.
//   - A verdict names what is short and what would fix it, in numbers. A red
//     word on its own is not a verdict.
//
// The joint is the reason the screen exists. The drawing shades the part of the
// column that falls inside the beam's depth, which is the joint's own
// definition in 6-6 on printed 6-64, and the rows under it print the joint
// shear against what the joint carries, Eq [6-58], with k_j read from table
// (6-15) on the two answers the table actually asks for: whether the column
// runs on, and how many faces the beams surround.

import 'package:material_ui/material_ui.dart';

import 'design/element_status.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'frame_joint_checks.dart';
import 'portal_frame_engine.dart';
import 'seismic_engine.dart' show DuctilityLevel;

class PortalFrameScreen extends StatefulWidget {
  const PortalFrameScreen({super.key});

  @override
  State<PortalFrameScreen> createState() => _PortalFrameScreenState();
}

class _PortalFrameScreenState extends State<PortalFrameScreen> {
  final _span = TextEditingController(text: '6.0');
  final _height = TextEditingController(text: '4.0');
  final _beamB = TextEditingController(text: '250');
  final _beamH = TextEditingController(text: '600');
  final _columnB = TextEditingController(text: '300');
  final _columnC = TextEditingController(text: '500');
  final _dead = TextEditingController(text: '20');
  final _live = TextEditingController(text: '10');
  final _fcu = TextEditingController(text: '30');
  final _fy = TextEditingController(text: '400');
  final _cover = TextEditingController(text: '50');
  final _topBar = TextEditingController(text: '16');
  final _bottomBar = TextEditingController(text: '16');
  final _stirrup = TextEditingController(text: '8');
  final _columnBar = TextEditingController(text: '16');
  final _faceBars = TextEditingController(text: '2');
  final _stirrupSpacing = TextEditingController();
  final _sideBars = TextEditingController(text: '1');

  PortalBase _base = PortalBase.fixed;
  PortalJointType _type = PortalJointType.type1;
  PortalConfinement _faces = PortalConfinement.fourFaces;
  bool _continuous = true;
  DuctilityLevel? _grade;

  List<TextEditingController> get _all => [
    _span,
    _height,
    _beamB,
    _beamH,
    _columnB,
    _columnC,
    _dead,
    _live,
    _fcu,
    _fy,
    _cover,
    _topBar,
    _bottomBar,
    _stirrup,
    _columnBar,
    _faceBars,
    _sideBars,
    _stirrupSpacing,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  /// A number the frame can be built from: present, and greater than zero.
  static bool _ok(String raw) {
    final v = double.tryParse(raw.trim());
    return v != null && v > 0;
  }

  static double _n(String raw, double fallback) {
    final v = double.tryParse(raw.trim());
    return v == null || v <= 0 ? fallback : v;
  }

  /// The fields that cannot be used, named as the screen labels them.
  List<String> _problems() {
    final out = <String>[];
    void check(String label, TextEditingController c) {
      if (!_ok(c.text)) out.add(label);
    }

    check(tr('Bay L'), _span);
    check(tr('Height h'), _height);
    check(tr('Beam b'), _beamB);
    check(tr('Beam h'), _beamH);
    check(tr('Column b'), _columnB);
    check(tr('Column c2'), _columnC);
    check(tr('Dead'), _dead);
    check(tr('Live'), _live);
    check(tr('f_cu'), _fcu);
    check(tr('f_y'), _fy);
    check(tr('Cover'), _cover);
    check(tr('Beam top bar'), _topBar);
    check(tr('Beam bottom bar'), _bottomBar);
    check(tr('Stirrup'), _stirrup);
    check(tr('Column bar'), _columnBar);
    check(tr('Bars per face'), _faceBars);
    check(tr('Bars per side'), _sideBars);
    return out;
  }

  PortalFrameInput get _input => PortalFrameInput(
    spanM: _n(_span.text, 6.0),
    heightM: _n(_height.text, 4.0),
    beamWidthMm: _n(_beamB.text, 250),
    beamDepthMm: _n(_beamH.text, 600),
    columnWidthMm: _n(_columnB.text, 300),
    columnDepthMm: _n(_columnC.text, 500),
    deadKNm: _n(_dead.text, 20),
    liveKNm: _n(_live.text, 10),
    fcu: _n(_fcu.text, 30),
    fy: _n(_fy.text, 400),
    coverMm: _n(_cover.text, 50),
    topBarMm: _n(_topBar.text, 16),
    bottomBarMm: _n(_bottomBar.text, 16),
    stirrupMm: _n(_stirrup.text, 8),
    columnBarMm: _n(_columnBar.text, 16),
    columnFaceBars: _n(_faceBars.text, 2).round(),
    columnSideBars: _n(_sideBars.text, 1).round(),
    base: _base,
    jointType: _type,
    confinement: _faces,
    columnContinuous: _continuous,
    ductility: _grade,
    columnStirrupSpacingMm: double.tryParse(_stirrupSpacing.text.trim()),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inputs = <Widget>[
      SectionLabel('THE FRAME', trailing: 'OWN ENGINE'),
      _field(tr('Bay L'), _span, 'm'),
      _field(tr('Height h'), _height, 'm'),
      _field(tr('Beam b'), _beamB, 'mm'),
      _field(tr('Beam h'), _beamH, 'mm'),
      _field(tr('Column b'), _columnB, 'mm'),
      _field(tr('Column c2'), _columnC, 'mm'),
      _field(tr('Dead'), _dead, 'kN/m'),
      _field(tr('Live'), _live, 'kN/m'),
      SectionLabel('MATERIALS', trailing: 'OWN ENGINE'),
      _field(tr('f_cu'), _fcu, 'N/mm2'),
      _field(tr('f_y'), _fy, 'N/mm2'),
      _field(tr('Cover'), _cover, 'mm'),
      SectionLabel('THE JOINT, 6-6', trailing: 'OWN ENGINE'),
      _choice<PortalBase>(
        tr('Base'),
        _base,
        const [PortalBase.fixed, PortalBase.pinned],
        (v) => switch (v) {
          PortalBase.fixed => tr('Fixed'),
          PortalBase.pinned => tr('Pinned'),
        },
        (v) => setState(() => _base = v),
      ),
      _choice<PortalJointType>(
        tr('Type'),
        _type,
        const [PortalJointType.type1, PortalJointType.type2],
        (v) => '${tr('Type')} ${v.number}',
        (v) => setState(() => _type = v),
      ),
      _choice<PortalConfinement>(
        tr('Confined faces'),
        _faces,
        const [
          PortalConfinement.fourFaces,
          PortalConfinement.threeFaces,
          PortalConfinement.other,
        ],
        (v) => switch (v) {
          PortalConfinement.fourFaces => tr('Four'),
          PortalConfinement.threeFaces => tr('Three'),
          PortalConfinement.other => tr('Other'),
        },
        (v) => setState(() => _faces = v),
      ),
      _choice<bool>(
        tr('Column runs on'),
        _continuous,
        const [true, false],
        (v) => v ? tr('Continuous') : tr('Top storey'),
        (v) => setState(() => _continuous = v),
      ),
      _choice<DuctilityLevel?>(
        tr('Ductility, 6-8-2-1'),
        _grade,
        const [null, DuctilityLevel.limited, DuctilityLevel.adequate],
        (v) => switch (v) {
          DuctilityLevel.adequate => tr('Adequate'),
          DuctilityLevel.limited => tr('Limited'),
          _ => tr('Not stated'),
        },
        (v) => setState(() => _grade = v),
      ),
      _field(tr('Beam top bar'), _topBar, 'mm'),
      _field(tr('Beam bottom bar'), _bottomBar, 'mm'),
      _field(tr('Stirrup'), _stirrup, 'mm'),
      _field(tr('Column bar'), _columnBar, 'mm'),
      _field(tr('Bars per face'), _faceBars, ''),
      _field(tr('Bars per side'), _sideBars, ''),
      // Optional: 6-8-2-2-3 (أ) compares the column's stirrup spacing, and an
      // empty field is "not entered", not a number this screen supplies.
      _field(tr('Column stirrup spacing'), _stirrupSpacing, 'mm'),
    ];

    final problems = _problems();
    if (problems.isNotEmpty) {
      return SheetScaffold(
        title: tr('Standalone rigid frame'),
        subtitle: tr('ONE BAY / ONE STOREY / MONOLITHIC JOINT'),
        stateWord: ElementStatus.invalid.label(),
        stateColor: ElementStatus.invalid.colour(context),
        tabs: [tr('FRAME')],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          ...inputs,
          const SizedBox(height: 12),
          _note(
            '${tr('Inputs missing')}: ${problems.join('، ')}. '
            '${tr('Nothing below is computed until they are numbers above zero.')}',
            ElementStatus.invalid.colour(context),
          ),
        ],
      );
    }

    final d = designPortalFrame(_input);
    final stateColour = switch (d.verdict) {
      'FAIL' => p.fail,
      'REVIEW' => p.review,
      _ => p.pass,
    };
    return SheetScaffold(
      title: tr('Standalone rigid frame'),
      subtitle: tr('ONE BAY / ONE STOREY / MONOLITHIC JOINT'),
      stateWord: tr(d.verdict),
      stateColor: stateColour,
      tabs: [tr('FRAME')],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        ...inputs,
        const SizedBox(height: 12),
        SectionLabel('THE FRAME IT SOLVES', trailing: 'OWN ENGINE'),
        SizedBox(
          height: 220,
          child: CustomPaint(
            painter: _FramePainter(design: d, ink: p.ink, faint: p.muted),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 10),
        _row(
          tr('Beam hogging, at the face'),
          d.analysis.beamEndMomentAtFaceKNm,
          'kN.m',
        ),
        _row(
          tr('Beam sagging, midspan'),
          d.analysis.beamMidspanMomentKNm,
          'kN.m',
        ),
        _row(tr('Column moment, top'), d.analysis.columnTopMomentKNm, 'kN.m'),
        _row(tr('Column moment, base'), d.analysis.columnBaseMomentKNm, 'kN.m'),
        _row(tr('Column shear, Q_uCol'), d.analysis.columnShearKN, 'kN'),
        _row(tr('Column axial'), d.analysis.columnAxialKN, 'kN'),
        _row(tr('Sway'), d.analysis.swayMm, 'mm'),
        _row(tr('Bay widening under the thrust'), d.analysis.spreadMm, 'mm'),
        SectionLabel('THE COLUMN', trailing: 'OWN ENGINE'),
        _row(tr('Demand over capacity'), d.columnDemand.utilisation * 100, '%'),
        _row(
          tr('Moment it carries at this axial'),
          d.columnFix.momentCapacityKNm,
          'kN.m',
        ),
        _row(
          tr('Axial it carries at this moment'),
          d.columnFix.axialCapacityAtDemandMomentKN,
          'kN',
        ),
        _row(
          tr('One more bar a face gives'),
          d.columnFix.trialUtilisation * 100,
          '%',
        ),
        SectionLabel('THE JOINT, EQ [6-58]', trailing: 'CODE, p.6-66'),
        _row(tr('Q_ujh'), d.joint.qUjhKN, 'kN'),
        _row(tr('b_j'), d.joint.bjMm, 'mm'),
        _row(tr('A_j = b_j c2'), d.joint.ajMm2, 'mm2'),
        _row(tr('k_j, table 6-15'), d.joint.kj, ''),
        _row(tr('Q_ujmax'), d.joint.qUjmaxKN, 'kN'),
        _row(tr('Demand over capacity'), d.joint.utilisation * 100, '%'),
        SectionLabel('THE CAGE, CONTINUOUS', trailing: 'OWN ENGINE'),
        _row(tr('Beam bar L_d, eta 1.30'), d.continuity.beamTopLdMm, 'mm'),
        _row(
          tr('After A_s req / A_s prov'),
          d.continuity.beamTopLdReducedMm,
          'mm',
        ),
        _row(
          tr('Offered through the joint'),
          d.continuity.beamTopAvailableMm,
          'mm',
        ),
        _row(tr('Column bar L_d'), d.continuity.columnBarLdMm, 'mm'),
        _row(
          tr('Offered into the beam'),
          d.continuity.columnBarAvailableMm,
          'mm',
        ),
        _row(
          tr('Column depth that would work'),
          d.continuity.columnDepthNeededMm,
          'mm',
        ),
        _row(tr('Largest bar that works'), d.continuity.barNeededMm, 'mm'),
        _row(tr('With a 90 degree hook'), d.continuity.beamTopLdHookedMm, 'mm'),
        _row(tr('Bend diameter, table 4-7'), d.continuity.bendDiameterMm, 'mm'),
        _word(
          tr('Bar end, 150 mm from the axis'),
          '${d.continuity.supportEndMm.toStringAsFixed(0)} mm',
          d.continuity.supportEndOk,
        ),
        _word(
          tr('Cover, 2 phi minimum'),
          d.continuity.coverOk ? tr('Met') : tr('Short'),
          d.continuity.coverOk,
        ),
        SectionLabel(
          _grade == DuctilityLevel.limited
              ? '6-8-2-2-3 · THE COLUMN AT THE JOINT'
              : '6-8-2-3-2 · THE COLUMN AT THE JOINT',
          trailing: _grade == DuctilityLevel.limited
              ? 'CODE, p.6-84'
              : 'CODE, p.6-87',
        ),
        for (final c in d.jointChecks) _check(c),
        const SizedBox(height: 8),
        _note(_verdictAr(d), stateColour),
        _note(
          tr(
            'The joint is the part of the column inside the beam\'s depth, '
            '6-6 on printed 6-64. k_j is table (6-15) on printed 6-67, read '
            'on continuity and on the faces the beams surround - two separate '
            'questions, and the type (1) or (2) of 6-6-1 is a third: it sets '
            'lambda to 1.0 or 1.25 in Eqs [6-57a] and [6-57b], never 1.5, '
            'which belongs to the shear walls of 6-8-3.',
          ),
          p.muted,
        ),
      ],
    );
  }

  /// The verdict in Arabic, composed here from the numbers the engine
  /// computed, so the sentence the engineer reads is the sentence the rows
  /// above it add up to - and so it names the next move, not only the failure.
  String _verdictAr(PortalFrameDesign d) {
    final jointFailures = frameJointFailures(d.jointChecks);
    if (jointFailures.isNotEmpty) {
      final f = jointFailures.first;
      final fix = f.atMost
          ? 'ده تفصيل كانات، بيتصلح بكانات أقرب مش بمقطع أكبر.'
          : 'ده شرط على القطاع نفسه، والحديد مش بيصلحه.';
      return 'بند ${f.clause} (${f.item}): ${f.text} — ${f.displayLine}. $fix';
    }
    if (!d.joint.passes) {
      return 'قص الوصلة ${d.joint.qUjhKN.toStringAsFixed(1)} كN أكبر من '
          '${d.joint.qUjmaxKN.toStringAsFixed(1)} كN اللي الوصلة بتشيلها، '
          'معادلة [6-58]. الحديد مش بيحل ده؛ اللي بيحله: توسيع الوصلة '
          '(عرض الكمرة أو عمق العمود)، أو تحسين الإحاطة، أو تقليل λ بنوع (١) '
          'لو الإطار مش مصمم للزلازل.';
    }
    if (!d.columnDemand.inside) {
      final fix = d.columnFix;
      final parts = <String>[
        'العمود بره منحنى التفاعل: '
            '${(d.columnDemand.utilisation * 100).toStringAsFixed(0)}٪ من المقطع. '
            'المقطع بيشيل ${fix.momentCapacityKNm.toStringAsFixed(1)} كN.م عند '
            'الحمل المحوري ده',
      ];
      if (fix.axialCapacityAtDemandMomentKN > 0) {
        parts.add(
          'أو ${fix.axialCapacityAtDemandMomentKN.toStringAsFixed(0)} كN عند '
          'العزم ده',
        );
      }
      final trial = fix.trialWorks
          ? 'ينفع: ${fix.trialFaceBars} سيخ في الوش و${fix.trialSideBars} في '
                'الجنب ← ${(fix.trialUtilisation * 100).toStringAsFixed(0)}٪'
          : 'ومش كفاية: ${fix.trialFaceBars} سيخ في الوش و${fix.trialSideBars} '
                'في الجنب ← ${(fix.trialUtilisation * 100).toStringAsFixed(0)}٪، '
                'فالمقطع نفسه محتاج يكبر';
      return '${parts.join('، ')}. والحل: قلّل العزم أو الحمل لحد الأرقام دي، '
          'أو زوّد المقطع، أو زوّد الحديد — $trial.';
    }
    if (!d.joint.confined) {
      return 'الوصلة مش محصورة بشرط الـ0.75 (بند 6-6-2 فقرة 7): مساحة الكمرة '
          '${d.joint.beamAreaMm2.toStringAsFixed(0)} مم² مقابل '
          '${(0.75 * d.joint.confinedFaceAreaMm2).toStringAsFixed(0)} مم² مطلوبة. '
          'وk_j هنا مقروء لوصلة محصورة، فالناتج مراجعة مش تمرير.';
    }
    if (!d.continuity.coverOk) {
      return 'الغطا ${d.input.coverMm.toStringAsFixed(0)} مم أصغر من 2φ = '
          '${(2 * d.input.topBarMm).toStringAsFixed(0)} مم (بند 4-2-5-4-1). '
          'زوّد الغطا أو قلّل قطر السيخ.';
    }
    if (!d.continuity.supportEndOk) {
      return 'نهاية سيخ الكمرة على ${d.continuity.supportEndMm.toStringAsFixed(0)} مم '
          'من محور الركيزة، والحد الأدنى ١٥٠ مم (بند ٤-٢-٥-٤-٧-أ).';
    }
    if (!d.continuity.anchored) {
      final hook = d.continuity.beamTopAnchoredWithHook
          ? 'الركنة ٩٠° بتنزّله لـ'
                '${d.continuity.beamTopLdHookedMm.toStringAsFixed(0)} مم '
                'وقطر الانحناء الداخلي ${d.continuity.bendDiameterMm.toStringAsFixed(0)} مم '
                '— فالركنة هي اللي متمّكّنه.'
          : 'والركنة ٩٠° بتنزّله لـ'
                '${d.continuity.beamTopLdHookedMm.toStringAsFixed(0)} مم ولسه '
                'مش كفاية.';
      return 'الحديد المستمر مش متمكّن مستقيم: سيخ الكمرة العلوي عايز '
          '${d.continuity.beamTopLdReducedMm.toStringAsFixed(0)} مم '
          '(η = ١٫٣٠ لأنه أفقي وتحت منه أكتر من ٣٠٠ مم خرسانة)، والوصلة بتدي '
          '${d.continuity.beamTopAvailableMm.toStringAsFixed(0)} مم. $hook '
          'والحلول: عمود بعمق ${d.continuity.columnDepthNeededMm.toStringAsFixed(0)} مم، '
          'أو سيخ مش أكبر من ${d.continuity.barNeededMm.toStringAsFixed(1)} مم، '
          'أو تقليل بنسبة الحديد المطلوب/الموجود — وده مطبَّق فوق أصلاً.';
    }
    return 'كل الفحوصات عدّت: القص، والعمود، والوصلة، والتمكين.';
  }

  Widget _field(String label, TextEditingController c, String unit) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: _style(10, context.palette.muted)),
        ),
        Expanded(
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: _ok(c.text)
                  ? context.palette.fill.withValues(alpha: 0.05)
                  : context.palette.fail.withValues(alpha: 0.12),
              border: Border.all(
                color: _ok(c.text)
                    ? context.palette.fill.withValues(alpha: 0.14)
                    : context.palette.fail,
              ),
            ),
            child: TextField(
              controller: c,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              cursorColor: context.palette.ink,
              style: _style(11, context.palette.ink),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(unit, style: _style(8.5, context.palette.muted)),
          ),
        ),
      ],
    ),
  );

  Widget _choice<T>(
    String label,
    T value,
    List<T> options,
    String Function(T) word,
    void Function(T) onPick,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: _style(10, context.palette.muted)),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final o in options)
                GestureDetector(
                  onTap: () => onPick(o),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: o == value
                          ? context.palette.brand.withValues(alpha: 0.18)
                          : context.palette.fill.withValues(alpha: 0.05),
                      border: Border.all(
                        color: o == value
                            ? context.palette.brand
                            : context.palette.fill.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      word(o),
                      style: _style(
                        9.5,
                        o == value
                            ? context.palette.brand
                            : context.palette.inkSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row(String label, double value, String unit) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _style(10, context.palette.muted))),
        Text(
          '${value.toStringAsFixed(value.abs() >= 1000 ? 0 : 2)} $unit',
          style: _style(10.5, context.palette.ink),
        ),
      ],
    ),
  );

  Widget _word(String label, String word, bool ok) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _style(10, context.palette.muted))),
        Text(
          word,
          style: _style(10.5, ok ? context.palette.pass : context.palette.fail),
        ),
      ],
    ),
  );

  /// One row of 6-8-2-3-2: the letter and what it asks, the number against the
  /// number, and the line that says why. A row with no verdict wears its own
  /// word, never a tick.
  Widget _check(FrameJointCheck c) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '(${c.item}) ${c.text}',
                style: _style(10, context.palette.muted),
              ),
            ),
            Text(
              switch (c.state) {
                FrameJointCheckState.passed => c.displayLine,
                FrameJointCheckState.failed => c.displayLine,
                FrameJointCheckState.notAsked => tr('not asked'),
                FrameJointCheckState.notComputed => tr('not computed'),
              },
              style: _style(
                10.5,
                switch (c.state) {
                  FrameJointCheckState.passed => context.palette.pass,
                  FrameJointCheckState.failed => context.palette.fail,
                  _ => context.palette.muted,
                },
              ),
            ),
          ],
        ),
        Text(c.note, style: _style(9, context.palette.inkSoft)),
      ],
    ),
  );

  Widget _note(String text, Color colour) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colour.withValues(alpha: 0.45)),
        color: colour.withValues(alpha: 0.06),
      ),
      child: Text(text, style: _style(10, context.palette.inkSoft)),
    ),
  );

  static TextStyle _style(double size, Color colour) => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['NotoSansArabic'],
    fontSize: size,
    color: colour,
  );
}

/// The frame, drawn to scale, with the joint shaded.
class _FramePainter extends CustomPainter {
  _FramePainter({required this.design, required this.ink, required this.faint});

  final PortalFrameDesign design;
  final Color ink, faint;

  @override
  void paint(Canvas canvas, Size size) {
    final i = design.input;
    const margin = 34.0;
    final w = size.width - margin * 2;
    final h = size.height - margin * 2;
    final span = i.spanM;
    final height = i.heightM;
    final beamDepthM = i.beamDepthMm / 1000;
    final columnWidthM = i.columnWidthMm / 1000;

    // One scale for both axes, so the frame is drawn as it is: a 6 m bay at
    // 4 m high looks wide, not square.
    final sx = w / span;
    final sy = h / (height + beamDepthM);
    final s = sx < sy ? sx : sy;
    final originX = margin + (w - span * s) / 2;
    final groundY = size.height - margin;

    double x(double metres) => originX + metres * s;
    double y(double metres) => groundY - metres * s;

    final fill = Paint()..color = faint.withValues(alpha: 0.10);
    final edge = Paint()
      ..color = ink.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Columns, from the ground to the beam's soffit.
    final colHalf = columnWidthM / 2;
    final leftRect = Rect.fromLTRB(
      x(-colHalf),
      y(height - beamDepthM),
      x(colHalf),
      y(0),
    );
    final rightRect = Rect.fromLTRB(
      x(span - colHalf),
      y(height - beamDepthM),
      x(span + colHalf),
      y(0),
    );
    // The beam, cast through both joints: one element, not three.
    final beamRect = Rect.fromLTRB(
      x(-colHalf),
      y(height),
      x(span + colHalf),
      y(height - beamDepthM),
    );
    for (final r in [leftRect, rightRect, beamRect]) {
      canvas.drawRect(r, fill);
      canvas.drawRect(r, edge);
    }

    // The joint: the part of the column inside the beam's depth.
    final jointPaint = Paint()..color = ink.withValues(alpha: 0.28);
    for (final cx in [0.0, span]) {
      canvas.drawRect(
        Rect.fromLTRB(
          x(cx - colHalf),
          y(height),
          x(cx + colHalf),
          y(height - beamDepthM),
        ),
        jointPaint,
      );
    }

    // The ground.
    canvas.drawLine(
      Offset(margin - 10, groundY),
      Offset(size.width - margin + 10, groundY),
      Paint()
        ..color = faint.withValues(alpha: 0.5)
        ..strokeWidth = 1,
    );

    _text(
      canvas,
      '${span.toStringAsFixed(2)} m',
      Offset(x(span / 2), groundY + 6),
      faint,
      9,
    );
    _text(
      canvas,
      '${height.toStringAsFixed(2)} m',
      Offset(margin - 4, y(height / 2)),
      faint,
      9,
    );
    _text(
      canvas,
      'M ${design.analysis.beamEndMomentAtFaceKNm.toStringAsFixed(1)}',
      Offset(x(colHalf) + 2, y(height) - 14),
      ink,
      9,
    );
    _text(
      canvas,
      'Q ${design.joint.qUjhKN.toStringAsFixed(1)}',
      Offset(x(span / 2) - 16, y(height) - 14),
      ink,
      9,
    );
  }

  void _text(Canvas canvas, String s, Offset at, Color colour, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(color: colour, fontSize: size, fontFamily: 'Manrope'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) =>
      old.design != design || old.ink != ink || old.faint != faint;
}
