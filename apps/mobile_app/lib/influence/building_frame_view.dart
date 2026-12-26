/// فريم المبنى: شبكة المشروع نفسها، بأعضائها ومقاطعها الحقيقية، محوّلة لإطار
/// يحلّه محرك الإطار. المحور والخط بيتغيروا من فوق، وكل رقم على الشاشة نتيجة
/// حل كامل، ومكتوب جنبه إيه هو.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../building_model.dart';
import '../design/system/tokens.dart';
import 'pick_chip.dart';
import 'building_frame.dart';
import 'frame_model.dart';
import 'frame_painter.dart';
import 'frame_solver.dart';
import 'influence_line.dart';
import 'influence_painters.dart';

class BuildingFrameView extends StatefulWidget {
  const BuildingFrameView({
    super.key,
    this.initialAxis = 'X',
    this.initialLine = 0,
  });

  final String initialAxis;
  final int initialLine;

  @override
  State<BuildingFrameView> createState() => _BuildingFrameViewState();
}

class _BuildingFrameViewState extends State<BuildingFrameView> {
  late String _axis = widget.initialAxis;
  late int _line = widget.initialLine;
  FrameSupport _base = FrameSupport.fixed;
  int? _member;
  int _ilKind = 2; // 0 = R (reaction at the first base), 1 = Q, 2 = M
  double _targetX = 0.5;

  /// The project's own model, exactly as every other screen reads it, storey
  /// heights included. This screen used to build its own from a single height,
  /// which threw away the per-storey heights the project holds and solved a
  /// building whose storeys are all equal - a model of its own making, not the
  /// one on screen. Nothing is typed here: it shows the building.
  BuildingModel get _building => AppState.instance.model;

  /// No open project, no building. The screen says so instead of drawing a
  /// default one: a number about a building that is not his is worse than no
  /// number.
  bool get _hasProject => AppState.instance.project != null;

  /// No open project: say what is missing, and draw nothing.
  Widget _missingInputs(Palette p) => Padding(
    padding: const EdgeInsets.all(16),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.warning),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'مدخلات ناقصة',
            style: TextStyle(
              color: p.warning,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'مفيش مشروع مفتوح، فمفيش مبنى أقرأ منه المناسيب والبحور. '
            'افتح مشروع أو اكتب أبعاده من شاشة المشروع، والشاشة تقرا منه.',
            style: TextStyle(color: p.textSecondary, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final colors = InfluenceColors(
      p.textPrimary,
      p.textSecondary,
      p.accent,
      p.warning,
      palette: p,
    );
    if (!_hasProject) return _missingInputs(p);
    final building = _building;
    final lines = _axis == 'X' ? building.ySpans : building.xSpans;
    final line = _line < 0
        ? 0
        : (_line >= lines.length ? math.max(0, lines.length - 1) : _line);
    final bf = buildBuildingFrame(
      building,
      axis: _axis,
      lineIndex: line,
      baseSupport: _base,
    );
    final s = solveFrame(bf.model);
    final sections = [
      for (final m in bf.model.members)
        (bf.sectionByMember[m.label]!.bM, bf.sectionByMember[m.label]!.hM),
    ];
    final total = bf.perFloorKN * bf.floors;
    final sumR = s.reactions.values.fold(0.0, (a, r) => a + r.$2);
    final worst = s.ok ? worstMoment(s) : (value: 0.0, member: '-', x: 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(p, [
          Text(
            'فريم المبنى — من بيانات المشروع',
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
                'المحور',
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                'X',
                _axis == 'X',
                () => setState(() {
                  _axis = 'X';
                  _line = 0;
                  _member = null;
                }),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'Y',
                _axis == 'Y',
                () => setState(() {
                  _axis = 'Y';
                  _line = 0;
                  _member = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < lines.length; i++)
                _pick(
                  p,
                  'خط ${i + 1}',
                  line == i,
                  () => setState(() {
                    _line = i;
                    _member = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'قاعدة الأعمدة',
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              _pick(
                p,
                'مثبت',
                _base == FrameSupport.fixed,
                () => setState(() => _base = FrameSupport.fixed),
              ),
              const SizedBox(width: 6),
              _pick(
                p,
                'مفصلي',
                _base == FrameSupport.pin,
                () => setState(() => _base = FrameSupport.pin),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            bf.label,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.4,
            ),
          ),
        ]),
        _card(p, [
          Text(
            'الأعضاء بمقاطعها',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 320,
            child: LayoutBuilder(
              builder: (context, c) {
                final box = fitFrame(bf.model.nodes, Size(c.maxWidth, 320));
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _tap(box, d.localPosition, bf.model),
                  child: CustomPaint(
                    painter: FramePainter(
                      model: bf.model,
                      sections: sections,
                      selectedNode: null,
                      selectedMember: _member,
                      colors: colors,
                      background: p.surface,
                      slab: building.slabThicknessM,
                      showLineModel: false,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'المقاطع من محركي التصميم، لا من رقم مكتوب هنا: '
            'الأعمدة \u2066${_columnSectionsText(bf)}\u2069 مم، '
            'والكمرات \u2066${bf.beamSection.label}\u2069 مم '
            'لخط \u2066${_axis == 'X' ? 'X' : 'Y'}${line + 1}\u2069 من محرك الكمرات.',
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
        ]),
        _card(p, [
          Text(
            'الأرقام',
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
              _chip(p, 'الحمل الكلي', '${fmt(total)} kN'),
              _chip(p, 'Σ ردود القواعد', '${fmt(sumR)} kN'),
              _chip(p, 'الفرق', '${fmt(sumR - total)} kN'),
              _chip(p, 'باقي الاتزان', fmt(s.globalResidual)),
              _chip(p, 'أقصى M', '${fmt(worst.value)} kN·m'),
              _chip(p, 'عند', '${worst.member} · ${fmt(worst.x)} m'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.ok
                ? 'الحل: \u2066${bf.model.members.length}\u2069 عضو · '
                      '\u2066${bf.model.nodes.length}\u2069 عقدة · '
                      'المقاطع من المحركين: أعمدة \u2066${_columnSectionsText(bf)}\u2069، '
                      'كمرات \u2066${bf.beamSection.label}\u2069 مم.'
                : 'الشكل غير مستقر: ${s.error}',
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
          _memberTable(p, bf, s),
        ]),
        // The two loads, side by side: what this frame carries and what the
        // beam design sizes on. The numbers, not advice - a warning that says
        // "do not compare" while the two differ by a few per cent teaches a
        // reader to ignore warnings.
        if (frameLoadLine(bf) case final line?)
          _card(p, [
            Text(
              line,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ]),
        _ilCard(p, colors, bf, s),
        _card(p, [
          Text(
            'التحقق: اتزان الإطار كله (ΣR = الحمل) وباقي الاتزان، والكمرة الصلبة '
            'H·h/2، والحالات المغلقة للإطار البسيط في tool/frame_check.dart.',
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.5),
          ),
        ]),
      ],
    );
  }

  /// The column sections as the engine sized them, grouped by the storeys that
  /// share a size: "450×450 للأدوار 1-3، 250×450 للأدوار 4-5".
  String _columnSectionsText(BuildingFrame bf) {
    final byLabel = <String, List<int>>{};
    for (var f = 0; f < bf.columnSections.length; f++) {
      for (final sec in bf.columnSections[f]) {
        byLabel.putIfAbsent(sec.label, () => []).add(f + 1);
      }
    }
    return byLabel.entries
        .map((e) => '${e.key} للأدوار ${e.value.first}-${e.value.last}')
        .join('، ');
  }

  void _tap(FrameBox box, Offset at, FrameModel model) {
    var best = -1;
    var bestD = 18.0;
    for (var i = 0; i < model.members.length; i++) {
      final a = model.nodes[model.members[i].i];
      final b = model.nodes[model.members[i].j];
      final pa = box.at(a.x, a.y), pb = box.at(b.x, b.y);
      final d = _distToSegment(at, pa, pb);
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best >= 0) setState(() => _member = best);
  }

  double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 < 1e-9) return (p - a).distance;
    var t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2;
    t = t.clamp(0.0, 1.0);
    return (p - Offset(a.dx + ab.dx * t, a.dy + ab.dy * t)).distance;
  }

  Widget _memberTable(Palette p, BuildingFrame bf, FrameSolution s) {
    final rows = <Widget>[
      Row(
        children: [
          _cell(p, 'العضو', head: true),
          _cell(p, 'المقطع', head: true),
          _cell(p, 'N', head: true),
          _cell(p, 'Q', head: true),
          _cell(p, 'M', head: true),
        ],
      ),
    ];
    for (var i = 0; i < bf.model.members.length; i++) {
      final m = bf.model.members[i];
      final sec = bf.sectionByMember[m.label]!;
      var nMax = 0.0, qMax = 0.0, mMax = 0.0;
      final len = bf.model.memberLength(m);
      for (var k = 0; k <= 10; k++) {
        final v = s.at(i, len * k / 10);
        if (v.n.abs() > nMax.abs()) nMax = v.n;
        if (v.q.abs() > qMax.abs()) qMax = v.q;
        if (v.m.abs() > mMax.abs()) mMax = v.m;
      }
      rows.add(
        Row(
          children: [
            _cell(p, m.label, on: i == _member),
            _cell(p, sec.label),
            _cell(p, fmt(nMax)),
            _cell(p, fmt(qMax)),
            _cell(p, fmt(mMax)),
          ],
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _ilCard(
    Palette p,
    InfluenceColors colors,
    BuildingFrame bf,
    FrameSolution s,
  ) {
    final beams = <int>[
      for (var i = 0; i < bf.model.members.length; i++)
        if (bf.model.members[i].label.startsWith('B')) i,
    ];
    final member =
        _member != null && bf.model.members[_member!].label.startsWith('B')
        ? _member!
        : (beams.isEmpty ? null : beams.last);
    if (member == null) return const SizedBox.shrink();
    final len = bf.model.memberLength(bf.model.members[member]);
    final x = (_targetX.clamp(0.05, 0.95)) * len;
    final il = frameInfluence(
      bf.model,
      pathMember: member,
      targetMember: member,
      targetX: x,
      steps: 16,
    );
    final values = _ilKind == 1 ? il.q : il.m;
    final line = InfluenceLine(
      '${_ilKind == 1 ? 'Q' : 'M'} @ ${fmt(x)}',
      il.positions,
      values,
    );
    return _card(p, [
      Text(
        'خط تأثير على الكمرة المختارة',
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'حمل وحدة ماشي على الكمرة ${bf.model.members[member].label}، والخط هو '
        '${_ilKind == 1 ? 'القص' : 'العزم'} عند مقطع على بعد ${fmt(x)} م من أولها. '
        'كل نقطة حل إطار كامل، مش صيغة كمرة.',
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Text(
            'المقطع',
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
          Expanded(
            child: Slider(
              value: _targetX,
              onChanged: (v) => setState(() => _targetX = v),
            ),
          ),
          Text(
            '${fmt(x)} m',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      Row(
        children: [
          _pick(p, 'القص Q', _ilKind == 1, () => setState(() => _ilKind = 1)),
          const SizedBox(width: 6),
          _pick(p, 'العزم M', _ilKind == 2, () => setState(() => _ilKind = 2)),
        ],
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 120,
        child: CustomPaint(
          painter: InfluencePainter(
            lines: [line],
            span: il.positions.isEmpty ? 1 : il.positions.last,
            colors: colors,
            background: p.surface,
          ),
        ),
      ),
      Text(
        '\u2066max ${fmt(values.reduce(math.max))}\u2069 · '
        '\u2066min ${_nz(values.reduce(math.min))}\u2069',
        style: TextStyle(color: p.textSecondary, fontSize: 10),
      ),
    ]);
  }

  /// A number that never prints as "-0.00".
  String _nz(double v) => v.abs() < 5e-3 ? '0.00' : fmt(v);

  Widget _cell(Palette p, String text, {bool head = false, bool on = false}) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(
            text,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: on ? p.brand : (head ? p.textSecondary : p.textPrimary),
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
      PickChip(label: label, on: on, onTap: tap, palette: p);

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


/// The load line the frame screen prints: what this frame's beams carry, what
/// the beam design sizes on, and the ratio between them. Pure, so a test can
/// hold the words to the engines' own numbers.
String? frameLoadLine(BuildingFrame bf) {
  if (bf.spanTotal <= 0) return null;
  final frameLoad = bf.perFloorKN / bf.spanTotal;
  final designLoad = bf.designLoadKNm;
  if (designLoad == null) return null;
  final ratio = frameLoad == 0 ? null : designLoad / frameLoad;
  return 'حمل الكمرة على الخط ده: الإطار شايل الجانب القصّي '
      'Q = ${frameLoad.toStringAsFixed(2)} ك.ن/م. والكمرة بتتصمم على الجانب '
      'العزمي P + وزن الحيطة والوزن الذاتي = ${designLoad.toStringAsFixed(2)} '
      'ك.ن/م${ratio == null ? '' : ' (×${ratio.toStringAsFixed(2)})'}.';
}
