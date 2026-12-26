import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'building_model.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'frame_actions_screen.dart';
import 'frame_loads.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'app_route.dart';

// The frame load calculation, on screen: every load on its own line, dead and
// live apart, the combination with its factors shown, and the joint loads that
// feed the frame drawn on the frame itself. Each field is editable and every
// edit re-runs the whole calculation.
class FrameLoadsScreen extends StatefulWidget {
  const FrameLoadsScreen({super.key});

  @override
  State<FrameLoadsScreen> createState() => _FrameLoadsScreenState();
}

class _FrameLoadsScreenState extends State<FrameLoadsScreen> {
  late final Map<String, TextEditingController> _edits = {};

  /// The one load this screen types: the live load, and it writes the same key
  /// the Loads screen writes, so there is one live load in the project.
  static const _editable = ['live'];

  /// The rest are printed, not typed. The slab's self weight comes from its
  /// thickness and the concrete's density, the dead load from the four Loads
  /// inputs, the wall from its weight and height, and the factors from the
  /// code: this screen used to keep its own boxes for them and write two of
  /// them to keys nothing reads, so an edit here was lost without a word.
  static const _printed = ['slabDead', 'finishes', 'wall', 'deadFactor'];

  /// The project's one load model, not a second set of fields of this screen's
  /// own: editing here edits the loads the beams and the slabs are designed on.
  /// The project's loads, or null while one of them is not entered. This
  /// screen used to force the model with a null check, so a project with no
  /// loads crashed it instead of saying what was missing.
  FrameLoadInputs? get _inputs =>
      FrameLoadInputs.ofLoads(AppState.instance.loads);

  @override
  void initState() {
    super.initState();
    final i = _inputs;
    if (i == null) return;
    _text('slabDead', i.slabDeadKnm2);
    _text('finishes', i.finishesDeadKnm2);
    _text('live', i.liveKnm2);
    _text('wall', i.wallKnm);
    _text('deadFactor', i.deadFactor);
    _text('liveFactor', i.liveFactor);
  }

  void _text(String key, double v) {
    final c = _edits[key] ??= TextEditingController();
    c.text = v == v.roundToDouble() ? v.toStringAsFixed(2) : v.toString();
  }

  /// The screen's field names to the load model's own. Only the live load is
  /// an input, so there is one entry.
  static const _loadKey = {'live': 'live'};

  void _commit(String key, String raw) {
    final v = parseNumber(raw);
    if (v == null) return;
    AppState.instance.setLoad(_loadKey[key]!, v);
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in _edits.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The project's own heights, or null when it holds only one.
  static List<double>? _storeyHeights() {
    final h = AppState.instance.numbers('model', 'storeyHeights', const []);
    return h.isEmpty ? null : h;
  }

  @override
  Widget build(BuildContext context) {
    final model = BuildingModel(
      xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
      ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
      floors: AppState.instance.number('model', 'floors', 5).round(),
      storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
      // The per-storey heights the project holds. Without these the model
      // repeated one height for every floor, and a building whose storeys
      // differ was solved as one that does not.
      storeyHeights: _storeyHeights(),
    );
    final inputs = _inputs;
    if (inputs == null) {
      return SheetScaffold(
        title: tr('Frame loads'),
        subtitle: tr('LOAD CALCULATION / THE FRAME IS FED BY THIS'),
        // Nothing is computed on this branch, so it claims no state: a chip
        // here would be a word about a number that does not exist.
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          Text(
            'This page is not computed: '
            '${model.designLoadMissing ?? "the loads are not entered"}. '
            'Enter the loads on the Loads screen and the frame fills itself.',
            style: TextStyle(color: context.palette.review, height: 1.5),
          ),
        ],
      );
    }
    final result = computeFrameLoads(model, inputs);
    final heaviest = result.heaviestJoint;
    // One frame, not the whole grid: the X beams on the first grid line, which
    // is the frame the elevation draws.
    final xLines = result.lines
        .where((l) => l.alongX && l.gridIndex == 0)
        .toList();

    return SheetScaffold(
      title: tr('Frame loads'),
      subtitle: tr('LOAD CALCULATION / THE FRAME IS FED BY THIS'),
      stateWord: tr('OWN ENGINE'),
      stateColor: context.palette.brand,
      tabs: [tr('LOADS')],
      tabIndex: 0,
      onTab: (_) {},
      actions: [
        GestureDetector(
          onTap: () =>
              Navigator.of(context)
                  .push(appRoute<void>((_) => const FrameActionsScreen())),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: context.palette.hairline),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              tr('Actions'),
              style: MTypeSheet.of(context).meta
                  .copyWith(color: context.palette.brand),
            ),
          ),
        ),
      ],
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Heaviest joint'),
                    style: MTypeSheet.of(context).meta,
                  ),
                  Text(
                    heaviest == null
                        ? '—'
                        : '${heaviest.loadKN.toStringAsFixed(1)} ${tr(unitOf('kN'))}',
                    style: MTypeSheet.of(context).value,
                  ),
                  Text(
                    heaviest == null
                        ? ''
                        : '${heaviest.name}  ·  ${tr('factored')}',
                    style: MTypeSheet.of(context).unit,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Total factored on the grid'),
                    style: MTypeSheet.of(context).meta,
                  ),
                  Text(
                    '${result.totalFactoredKnm.toStringAsFixed(1)} ${tr(unitOf('kN/m'))}',
                    style: MTypeSheet.of(context).value,
                  ),
                  Text(
                    '${result.lines.length} ${tr('beam lines')}',
                    style: MTypeSheet.of(context).unit,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionLabel(
          tr('WHAT THE LOADS ARE'),
          trailing: tr('dead and live apart, then combined'),
        ),
        const SizedBox(height: 6),
        for (final key in _editable) _field(model, key, inputs),
        for (final key in _printed) _printedRow(key, inputs),
        const SizedBox(height: 18),
        // The check that settles the load model: what the lines put on the
        // frame against the floor's own factored load. A wrong way of sharing
        // the slab out cannot hide behind it.
        SectionLabel(
          tr('THE BALANCE'),
          trailing: trf('{0} m² at {1} kN/m²', [
            result.floorAreaM2.toStringAsFixed(0),
            model.designLoadKnm2 == null
                ? tr('not entered')
                : _num(model.designLoadKnm2!.toStringAsFixed(3)),
          ]),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                tr('Slab on the frame'),
                style: MTypeSheet.of(context).item,
              ),
            ),
            Text(
              '${result.appliedSlabKN.toStringAsFixed(1)} ${tr(unitOf('kN'))}',
              style: MTypeSheet.of(context).value,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 74,
              child: Text(
                trf('{0} vs {1}', [
                  result.balancePercent.abs() < 0.005
                      ? '0.00%'
                      : '${result.balancePercent > 0 ? '+' : ''}${result.balancePercent.toStringAsFixed(2)}%',
                  result.expectedSlabKN.toStringAsFixed(1),
                ]),
                style: MTypeSheet.of(context).unit,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          _shareReason(result),
          style: MTypeSheet.of(context).unit.copyWith(height: 1.35),
        ),
        const SizedBox(height: 18),
        SectionLabel(tr('THE COMBINATION'), trailing: tr('as shown')),
        const SizedBox(height: 4),
        _combLine(tr('Dead'), inputs.deadFactor, result.totalDeadKnm),
        _combLine(tr('Live'), inputs.liveFactor, result.totalLiveKnm),
        const SizedBox(height: 2),
        Text(
          trf('wu = {0} × dead + {1} × live', [
            inputs.deadFactor.toStringAsFixed(2),
            inputs.liveFactor.toStringAsFixed(2),
          ]),
          style: MTypeSheet.of(context).unit,
        ),
        const SizedBox(height: 18),
        SectionLabel(tr('THE LINES'), trailing: tr('one line per beam')),
        const SizedBox(height: 6),
        for (final l in result.lines) _lineRow(l, inputs),
        const SizedBox(height: 18),
        SectionLabel(
          tr('THE FRAME'),
          trailing: trf('X frame, grid {0} m', ['0.0']),
        ),
        const SizedBox(height: 6),
        Container(
          height: 288,
          decoration: BoxDecoration(
            color: context.palette.fill.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.palette.hairline),
          ),
          padding: const EdgeInsets.all(10),
          child: CustomPaint(
            painter: FrameLoadDiagram(
              lines: xLines,
              storeys: model.floors,
              inputs: inputs,
              ink: context.palette.ink,
              soft: context.palette.muted,
              accent: context.palette.brand,
              titleText: trf('{0} spans · {1} storeys', [
                _num('${xLines.length}'),
                _num('${model.floors}'),
              ]),
              legendText: trf('wu per span: {0}', [
                _num(
                  '${xLines.map((l) => l.factoredKnm(inputs).toStringAsFixed(1)).join('  ·  ')} kN/m',
                ),
              ]),
              rtl: isArabic,
              spanLabel: (double m) => _num(m.toStringAsFixed(1)),
              metreLabel: tr('m'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'The frame analysis is fed by these numbers: every beam line carries its slab by its own '
            'tributary width, its own weight and the wall where there is one, and the live load '
            'separately. Each field above is editable and every edit re-runs the calculation and the '
            'frame with it.',
          ),
          style: MTypeSheet.of(context).unit.copyWith(height: 1.4),
        ),
      ],
    );
  }

  Widget _field(BuildingModel model, String key, FrameLoadInputs inputs) {
    final spec = switch (key) {
      'slabDead' => (tr('Slab self weight'), unitOf('kN/m²'), inputs.slabDeadKnm2),
      'finishes' => (
        tr('Finishes and services'),
        unitOf('kN/m²'),
        inputs.finishesDeadKnm2,
      ),
      'live' => (tr('Live load'), unitOf('kN/m²'), inputs.liveKnm2),
      'wall' => (tr('Wall on an exterior line'), unitOf('kN/m'), inputs.wallKnm),
      _ => (tr('Dead factor'), '-', inputs.deadFactor),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(spec.$1, style: MTypeSheet.of(context).item)),
          SizedBox(
            width: 78,
            child: TextField(
              controller: _edits[key],
              textAlign: TextAlign.right,
              style: MTypeSheet.of(context).item,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
              ),
              onSubmitted: (v) => _commit(key, v),
              onTapOutside: (_) => _commit(key, _edits[key]!.text),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              spec.$2,
              style: MTypeSheet.of(context).unit,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  /// A number the frame reads and this screen does not own: printed with where
  /// it comes from, so nothing on the row looks like a box that was skipped.
  Widget _printedRow(String key, FrameLoadInputs inputs) {
    final spec = switch (key) {
      'slabDead' => (tr('Slab self weight'), unitOf('kN/m²'), inputs.slabDeadKnm2),
      'finishes' => (
        tr('Finishes and services'),
        unitOf('kN/m²'),
        inputs.finishesDeadKnm2,
      ),
      'wall' => (tr('Wall on an exterior line'), unitOf('kN/m'), inputs.wallKnm),
      _ => (tr('Dead factor'), '-', inputs.deadFactor),
    };
    final source = switch (key) {
      'slabDead' => tr('thickness x density, from the model'),
      'finishes' => tr('the four Loads inputs, added'),
      'wall' => tr('weight x height, from the Loads screen'),
      _ => tr("the code's factor"),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(spec.$1, style: MTypeSheet.of(context).item),
                Text(source, style: MTypeSheet.of(context).unit),
              ],
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              _num(spec.$3.toStringAsFixed(3)),
              textAlign: TextAlign.right,
              style: MTypeSheet.of(context).item,
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              spec.$2,
              style: MTypeSheet.of(context).unit,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _combLine(String label, double factor, double total) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(label, style: MTypeSheet.of(context).item)),
        Text(
          '${factor.toStringAsFixed(2)} × ${total.toStringAsFixed(1)}',
          style: MTypeSheet.of(context).unit,
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 92,
          child: Text(
            '${(factor * total).toStringAsFixed(1)} kN/m',
            textAlign: TextAlign.right,
            style: MTypeSheet.of(context).value.copyWith(fontSize: 13),
          ),
        ),
      ],
    ),
  );

  /// A number inside an Arabic sentence: isolated, so the line cannot reorder
  /// it. In English it is left alone.
  String _num(String v) => isArabic ? sym(v) : v;

  /// The line's own place, in the screen's language: the axis and the grid line
  /// it sits on, both read from the line itself rather than from a stored
  /// English sentence.
  String _axisLabel(FrameLoadLine l) {
    final grid =
        RegExp(r'grid line ([0-9.]+)').firstMatch(l.axis)?.group(1) ?? '';
    return trf(
      l.alongX ? 'along X, on grid line {0} m' : 'along Y, on grid line {0} m',
      [_num(grid)],
    );
  }

  /// Why the lines do not have to add up to the floor, said where the numbers
  /// are, because a reader who adds a panel's four edges and compares them to
  /// the panel will otherwise be right to call it a bug.
  ///
  /// His Beams!Q is the larger of two expressions. The trapezoid divides a
  /// panel out exactly; the r^4 branch does not, and on any panel whose long
  /// side is more than about 1.06 times its short one the r^4 branch is the
  /// larger, so the four edges carry more than the panel. That is his rule.
  /// No second calculation here: the ratio is the one the card already shows.
  String _shareReason(FrameLoadResult result) {
    final expected = result.expectedSlabKN;
    if (expected <= 0) return '';
    final ratio = result.appliedSlabKN / expected;
    if ((ratio - 1).abs() < 0.005) {
      return tr(
        'The lines add up to the floor exactly: on these panels the trapezoid '
        'branch of his Beams!Q is the larger of its two, and that branch '
        'divides a panel out exactly.',
      );
    }
    return trf(
      'The lines add up to {0} times the floor, and that is his rule rather '
      'than a leak: Beams!Q is the larger of the trapezoid and the r^4 branch, '
      'and the r^4 branch is the larger whenever a panel is more than about '
      '1.06 times as long as it is wide. So a panel\'s four edges carry {1} kN '
      'against its {2} kN, and the surplus is in the sheet.',
      [
        ratio.toStringAsFixed(3),
        _num(result.appliedSlabKN.toStringAsFixed(1)),
        _num(expected.toStringAsFixed(1)),
      ],
    );
  }

  Widget _lineRow(FrameLoadLine l, FrameLoadInputs inputs) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            l.name,
            style: MTypeSheet.of(context).item
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_axisLabel(l), style: MTypeSheet.of(context).meta),
              const SizedBox(height: 1),
              Text(
                trf(
                  'slab {0} (his Q {1}) · self {2} · wall {3} · live {4} kN/m',
                  [
                    _num(l.slabDeadKnm.toStringAsFixed(1)),
                    _num(l.hisQKnm.toStringAsFixed(1)),
                    _num(l.selfWeightKnm.toStringAsFixed(1)),
                    _num(l.wallKnm.toStringAsFixed(1)),
                    _num(l.liveKnm.toStringAsFixed(1)),
                  ],
                ),
                style: MTypeSheet.of(context).unit,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              l.factoredKnm(inputs).toStringAsFixed(1),
              style: MTypeSheet.of(context).value.copyWith(fontSize: 13),
            ),
            Text(tr('wu kN/m'), style: MTypeSheet.of(context).meta),
          ],
        ),
      ],
    ),
  );
}

/// The X frame in elevation, its beams carrying arrows whose length is the
/// factored load on that beam. It is drawn from the calculation, not from a
/// picture: a heavier line draws a longer arrow, and a floor with no load draws
/// none.
class FrameLoadDiagram extends CustomPainter {
  const FrameLoadDiagram({
    required this.lines,
    required this.storeys,
    required this.inputs,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.titleText,
    required this.legendText,
    required this.rtl,
    required this.spanLabel,
    required this.metreLabel,
  });

  final List<FrameLoadLine> lines;
  final int storeys;
  final FrameLoadInputs inputs;
  final Color ink, soft, accent;
  final String titleText, legendText;
  final bool rtl;
  final String Function(double) spanLabel;
  final String metreLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (lines.isEmpty) return;
    final levels = storeys.clamp(1, 8);
    const headerH = 20.0, footerH = 48.0, pad = 10.0;
    final storeyH = (size.height - headerH - footerH) / levels;
    final maxLoad = lines
        .map((l) => l.factoredKnm(inputs))
        .fold(1.0, (a, b) => b > a ? b : a);

    final total = lines.fold(0.0, (a, l) => a + l.spanM);
    final scaleX = (size.width - 2 * pad) / total;
    final xs = <double>[pad];
    for (final l in lines) {
      xs.add(xs.last + l.spanM * scaleX);
    }

    final column = Paint()
      ..color = ink
      ..strokeWidth = 2.2;
    final beam = Paint()
      ..color = ink.withValues(alpha: 0.85)
      ..strokeWidth = 1.8;
    final arrow = Paint()
      ..color = accent
      ..strokeWidth = 1.3;

    final baseY = size.height - footerH;
    for (var s = 0; s < levels; s++) {
      final yFloor = baseY - s * storeyH;
      final yTop = yFloor - storeyH;
      // The columns of this storey.
      for (final cx in xs) {
        canvas.drawLine(Offset(cx, yFloor), Offset(cx, yTop), column);
      }
      // The beams at the top of the storey, and the load they carry, hanging
      // into the storey below them so nothing is drawn under the ground.
      for (var k = 0; k < lines.length; k++) {
        final a = Offset(xs[k], yTop), b = Offset(xs[k + 1], yTop);
        canvas.drawLine(a, b, beam);
        final l = lines[k];
        final h = 5 + 0.5 * storeyH * (l.factoredKnm(inputs) / maxLoad);
        final mid = Offset((a.dx + b.dx) / 2, yTop + 1);
        canvas.drawLine(mid, Offset(mid.dx, mid.dy + h), arrow);
        final head = Path()
          ..moveTo(mid.dx, mid.dy + h)
          ..lineTo(mid.dx - 3, mid.dy + h - 5)
          ..lineTo(mid.dx + 3, mid.dy + h - 5)
          ..close();
        canvas.drawPath(head, arrow);
      }
    }
    // The ground.
    canvas.drawLine(
      Offset(pad - 2, baseY),
      Offset(size.width - pad + 2, baseY),
      Paint()
        ..color = ink.withValues(alpha: 0.6)
        ..strokeWidth = 1.4,
    );

    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;
    // The bay dimensions, under the ground: the picture says its own spans.
    final dimY = baseY + 12;
    final dim = Paint()
      ..color = soft.withValues(alpha: 0.85)
      ..strokeWidth = 0.9;
    canvas.drawLine(Offset(pad, dimY), Offset(size.width - pad, dimY), dim);
    for (final cx in xs) {
      canvas.drawLine(Offset(cx, dimY - 3), Offset(cx, dimY + 3), dim);
    }
    for (var k = 0; k < lines.length; k++) {
      final mid = (xs[k] + xs[k + 1]) / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: spanLabel(lines[k].spanM),
          style: TextStyle(
            color: soft,
            fontSize: 9,
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          ),
        ),
        textDirection: dir,
      )..layout();
      tp.paint(canvas, Offset(mid - tp.width / 2, dimY + 2));
    }
    final unit = TextPainter(
      text: TextSpan(
        text: metreLabel,
        style: TextStyle(
          color: soft,
          fontSize: 9,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: dir,
    )..layout();
    unit.paint(
      canvas,
      Offset(rtl ? pad - unit.width - 2 : size.width - pad + 2, dimY + 2),
    );

    final title = TextPainter(
      text: TextSpan(
        text: titleText,
        style: TextStyle(
          color: soft,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: dir,
    )..layout();
    title.paint(canvas, Offset(rtl ? size.width - pad - title.width : pad, 2));

    final legend = TextPainter(
      text: TextSpan(
        text: legendText,
        style: TextStyle(
          color: accent,
          fontSize: 9,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: dir,
    )..layout(maxWidth: size.width - 2 * pad);
    legend.paint(
      canvas,
      Offset(
        rtl ? size.width - pad - legend.width : pad,
        size.height - legend.height - 3,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant FrameLoadDiagram old) =>
      old.lines != lines ||
      old.storeys != storeys ||
      old.ink != ink ||
      old.inputs != inputs ||
      old.titleText != titleText ||
      old.legendText != legendText ||
      old.rtl != rtl;
}
