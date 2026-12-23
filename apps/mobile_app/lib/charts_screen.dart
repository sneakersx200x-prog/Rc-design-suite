// The charts room: the column's interaction diagram, drawn from the design
// engine and read against the design.
//
// What the room is for, in his words: press an element and see where it sits on
// the diagram; change the section or the steel and watch the curve itself move;
// and when the point is outside, be told by how much and what would bring it
// back in - by arithmetic, not by a suggestion.
//
// The numbers are the design path's. The curve is the same section model the
// design path carries (see column_interaction.dart), so the diagram and the
// column row are two readings of one section, and the tests hold them together.

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'column_interaction.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key, this.model});

  /// The building to design. The app passes nothing and the screen designs the
  /// project's own model, the same pass the columns screen runs.
  final BuildingModel? model;

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  ColumnConvergence? _convergence;

  /// The what-if ring. Off by default: the room shows his design. On, it draws
  /// the section with a ring he picks, and every number it prints carries the
  /// word WHAT-IF so it can never be read as the design's own.
  bool _whatIf = false;
  int? _whatIfBars;
  ColumnConvergence get convergence => _convergence ??= _converge();

  ColumnsDesign get design => convergence.design;

  late int _row = _governingRow();
  int _tab = 0;

  /// What he typed on this screen goes into the project, exactly as it does on
  /// the columns screen. There is one section on this screen because there is
  /// one section in the design: the curve, the header, the verdict and the
  /// column row all read the same row. A room that drew its own section beside
  /// the row's would be two designs wearing one label.
  Timer? _settle;

  void _setSection({double? b, double? h}) {
    if (b != null && b > 0) AppState.instance.touch('columns', '${_group.code}:b', b);
    if (h != null && h > 0) AppState.instance.touch('columns', '${_group.code}:h', h);
    setState(() {});
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _convergence = _converge());
    });
  }

  /// The design before anything he typed, which is where the override keys
  /// come from. Reading them off [design] would ask for the design to build
  /// itself to find out what to build.
  late final ColumnsDesign _base = modelColumnDesign(
    widget.model ?? AppState.instance.model,
  );

  /// What he typed on this screen and on the columns screen: one set of
  /// overrides, so the section on the chart is the section in the design.
  Map<String, double> get _overrides {
    final out = <String, double>{};
    for (final g in _base.groups) {
      for (final k in ['b', 'h', 'pu']) {
        final v = AppState.instance.number('columns', '${g.code}:$k', 0);
        if (v > 0) out['${g.code}:$k'] = v;
      }
    }
    return out;
  }

  ColumnConvergence _converge() => convergeColumns(
    widget.model ?? AppState.instance.model,
    overrides: _overrides,
  );

  int _governingRow() {
    var best = 0;
    var worst = -1.0;
    final groups = design.groups;
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  ColumnGroupResult get _group => design.groups[_row];

  /// The section as it stands now: the row's, with anything he typed here.
  ColumnSectionInput get _section {
    final g = _group;
    final c = design.config;
    final dPrime = c.coverMm + c.stirrupDiaMm + g.barDiaMm / 2;
    final b = g.bMm;
    final h = g.hMm;
    // The ring is the engine's: it sizes the steel from the section and the
    // load, so a bar count typed here would be a second design. Changing the
    // section changes the steel with it, which is what he asked to watch.
    final total = _whatIf ? (_whatIfBars ?? g.barCount) : g.barCount;
    final ring = ringLayout(total, bMm: b, hMm: h);
    return ColumnSectionInput(
      depthMm: b,
      widthMm: h,
      dPrimeMm: dPrime,
      faceBars: ring.$2,
      sideBars: ring.$1,
      barDiaMm: g.barDiaMm,
      fcu: c.fcu,
      fy: c.fy,
    );
  }

  ColumnInteractionCurve? _curve;
  ColumnSectionInput? _curveOf;

  ColumnInteractionCurve get curve {
    final s = _section;
    final key = _curveOf;
    if (_curve != null &&
        key != null &&
        key.depthMm == s.depthMm &&
        key.widthMm == s.widthMm &&
        key.faceBars == s.faceBars &&
        key.sideBars == s.sideBars &&
        key.barDiaMm == s.barDiaMm) {
      return _curve!;
    }
    final built = ColumnInteractionCurve.of(s);
    _curve = built;
    _curveOf = s;
    return built;
  }

  void _reset() {
    AppState.instance.touch('columns', '${_group.code}:b', 0);
    AppState.instance.touch('columns', '${_group.code}:h', 0);
    setState(() {});
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _convergence = _converge());
    });
  }

  @override
  void dispose() {
    _settle?.cancel();
    AppState.instance.flush();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = _group;
    final c = curve;
    // One demand, two readings of it, both computed here so the header and the
    // badge cannot come from different numbers.
    final read = c.demandAt(g.mEqXKNm, g.pdKN);
    final engineU = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
    final axialGoverns = g.axialUtil >= g.bendingUtil;
    return SheetScaffold(
      title: tr('Charts'),
      subtitle: tr('CHARTS / INTERACTION'),
      stateWord: tr('LIVE'),
      stateColor: context.palette.brand,
      tabs: [tr('COLUMN M–N'), tr('BIAXIAL')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        _Line(
          text:
              '${g.code}  ·  ${g.bMm.round()}×${g.hMm.round()} mm'
              '  ·  ${g.barLayout}  ·  ${tr('group')} ${g.group}',
        ),
        _Line(
          // Two models, each named. The row's own check is the engine's
          // bilinear one; the curve reads the same demand against the section's
          // real diagram. When they disagree the screen says which is which
          // instead of printing one and hiding the other.
          text:
              '${tr('the row checks')} ${engineU.toStringAsFixed(3)}'
              ' (${tr('governed by')} ${axialGoverns ? tr('the axial') : tr('the biaxial chord')})'
              '  ·  ${_whatIf ? 'WHAT-IF ' : ''}${tr('the curve reads')} ${read.utilisation.toStringAsFixed(3)}'
              ' (${read.axialOnly ? tr('the axial alone') : read.axialGoverns ? tr('the axial') : tr('the moment')})'
              '  ·  ${tr('biaxial chord')} ${g.bendingUtil.toStringAsFixed(3)}',
        ),
        if (_whatIf)
          _Line(
            text:
                'WHAT-IF · ${tr('the curve is drawn for')} '
                '${g.bMm.round()}×${g.hMm.round()} mm ${_section.barCount}Φ${g.barDiaMm.round()}'
                '  ·  ${tr('the row is')} ${g.bMm.round()}×${g.hMm.round()} mm '
                '${g.barLayout} (${engineU.toStringAsFixed(3)})',
            small: true,
          ),
        const SizedBox(height: 8),
        _ColumnPicker(
          groups: design.groups,
          selected: _row,
          onPick: (i) => setState(() => _row = i),
        ),
        const SizedBox(height: 12),
        if (_tab == 0)
          _MnPanel(
            group: g,
            curve: c,
            config: design.config,
            section: _section,
            read: read,
            steel: SteelLimit(
              pct: _section.steelAreaMm2 / _section.grossAreaMm2 * 100,
              maxPct: SteelLimit.maxPctFor(g.type),
              type: g.type,
            ),
            whatIf: _whatIf,
            onWhatIf: (on) => setState(() {
              _whatIf = on;
              _whatIfBars ??= g.barCount;
            }),
            onWhatIfBars: (n) => setState(() => _whatIfBars = n),
            onB: (v) => _setSection(b: v),
            onH: (v) => _setSection(h: v),
            onReset: _reset,
          )
        else
          _BiaxialPanel(group: g, config: design.config, curve: c),
      ],
    );
  }
}

// ---- the column picker ----------------------------------------------------

class _ColumnPicker extends StatelessWidget {
  const _ColumnPicker({
    required this.groups,
    required this.selected,
    required this.onPick,
  });

  final List<ColumnGroupResult> groups;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: groups.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final on = i == selected;
          final g = groups[i];
          final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
          // A column at or over 0.95 of its own capacity is marked, so a row
          // that is one rounding from failing is not read as comfortable.
          final edge = u >= 0.95;
          final edgeColor = u >= 1.0 ? p.fail : p.review;
          return GestureDetector(
            onTap: () => onPick(i),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: on ? p.brand.withValues(alpha: 0.16) : p.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: on ? p.brand : (edge ? edgeColor : p.hairline),
                ),
              ),
              child: Text(
                '${g.code}  ${g.bMm.round()}×${g.hMm.round()}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                  color: on ? p.brand : (edge ? edgeColor : p.inkSoft),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---- the M–N panel --------------------------------------------------------

class _MnPanel extends StatelessWidget {
  const _MnPanel({
    required this.group,
    required this.curve,
    required this.config,
    required this.section,
    required this.read,
    required this.steel,
    required this.whatIf,
    required this.onWhatIf,
    required this.onWhatIfBars,
    required this.onB,
    required this.onH,
    required this.onReset,
  });

  final ColumnGroupResult group;
  final ColumnInteractionCurve curve;
  final ColumnsConfig config;
  final ColumnSectionInput section;

  /// The demand read against this section's own diagram, computed once in the
  /// screen and used by the badge and the note under it.
  final DemandReadout read;

  /// The steel provided against the ceiling the engine carries in its config.
  final SteelLimit steel;

  final bool whatIf;
  final ValueChanged<bool> onWhatIf;
  final ValueChanged<int> onWhatIfBars;
  final ValueChanged<double> onB;
  final ValueChanged<double> onH;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // The demand, on the pair the design path checks: the equivalent moment on
    // the governing axis and the magnified axial. The raw pair is plotted
    // beside it, lighter, and never decides anything.
    final mEq = group.mEqXKNm;
    final n = group.pdKN;
    final rawM = group.mdXKNm;
    final rawN = group.puKN;

    final capAtN = curve.momentCapacityAt(n);
    // A ring over the code's ceiling is not buildable, so the section is
    // outside whatever the curve carries. The curve cannot say that: it is
    // drawn from the steel, and the steel is the problem.
    final inside = read.inside && !steel.over;
    final badge = steel.over
        ? '${whatIf ? 'WHAT-IF · ' : ''}${tr('OUTSIDE')} · ${steel.sentence}'
        : '${whatIf ? 'WHAT-IF · ' : ''}'
              '${demandWords(read, utilisation: read.utilisation)}';
    final options = inside
        ? const <InteractionOption>[]
        : optionsToFit(
            section: section,
            mKNm: mEq,
            nKN: n,
            maxDimMm: config.maxDimMm,
            barDiaMm: section.barDiaMm,
          );
    final fix = options.where((o) => o.inside).cast<InteractionOption?>().firstWhere(
      (o) => o != null,
      orElse: () => null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Key(label: tr('M'), value: '${mEq.toStringAsFixed(1)} kN·m'),
                  const SizedBox(width: 14),
                  _Key(label: tr('N'), value: '${n.toStringAsFixed(1)} kN'),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _Verdict(inside: inside, text: badge),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 0.95,
                child: CustomPaint(
                  painter: InteractionPainter(
                    palette: p,
                    curve: curve,
                    mKNm: mEq,
                    nKN: n,
                    rawMKNm: rawM,
                    rawNKN: rawN,
                    inside: inside,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text: n > curve.axialCapacityKN
                    ? '${tr('The axial alone is over the capacity')}: '
                          '${n.toStringAsFixed(1)} kN ${tr('against')} '
                          '${curve.axialCapacityKN.toStringAsFixed(1)} kN'
                    : '${tr('The section carries at this axial')}: '
                          '${capAtN.toStringAsFixed(1)} kN·m  ·  '
                          '${tr('axial capacity')} ${curve.axialCapacityKN.toStringAsFixed(1)} kN',
              ),
              _Line(
                text:
                    '${tr('Raw demand')}: M ${rawM.toStringAsFixed(1)} kN·m, '
                    'N ${rawN.toStringAsFixed(1)} kN  ·  ${tr('shown, not used for the verdict')}',
              ),
              _Line(
                text:
                    'Pu ${rawN.toStringAsFixed(1)} kN → pd ${n.toStringAsFixed(1)} kN '
                    '(${tr('raised for slenderness and the minimum eccentricity, which is what the row checks')})',
                small: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('THE SECTION THE CURVE IS DRAWN FOR'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _EditField(
                      label: tr('b (mm)'),
                      value: section.depthMm,
                      onChanged: onB,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _EditField(
                      label: tr('h (mm)'),
                      value: section.widthMm,
                      onChanged: onH,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReadOut(
                      label: tr('bars'),
                      value: '${section.barCount}Φ${section.barDiaMm.round()}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Chip(
                    label: 'WHAT-IF',
                    on: whatIf,
                    onTap: () => onWhatIf(!whatIf),
                  ),
                  if (whatIf) ...[
                    const SizedBox(width: 8),
                    _Step(
                      onMinus: section.barCount > 4
                          ? () => onWhatIfBars(section.barCount - 2)
                          : null,
                      onPlus: () => onWhatIfBars(section.barCount + 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${section.barCount}Φ${section.barDiaMm.round()}',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    '${tr('the steel ceiling')}: ${SteelLimit.maxPctFor(group.type).toStringAsFixed(0)}% '
                    '(${SteelLimit.positionWord(group.type)} column)  ·  '
                    'ECP ${SteelLimit.page}, cl. ${SteelLimit.clause}',
                small: true,
              ),
              Row(
                children: [
                  Expanded(
                    child: _Line(
                      text:
                          '${whatIf ? 'WHAT-IF ' : ''}${tr('ring')}: ${section.barCount}Φ${section.barDiaMm.round()}'
                          '  ·  ${tr('steel')} ${(section.steelAreaMm2 / section.grossAreaMm2 * 100).toStringAsFixed(2)}%'
                          '  ·  ${tr('the ring is the engine\'s, from this section and this load')}',
                    ),
                  ),
                  TextButton(
                    onPressed: onReset,
                    child: Text(tr('Back to the row')),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!inside) ...[
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  badge,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: p.fail,
                  ),
                ),
                const SizedBox(height: 8),
                if (fix != null)
                  _Line(
                    text:
                        '${fix.kind == 'steel' ? tr('More steel') : tr('A bigger section')}: '
                        '${fix.bMm.round()}×${fix.hMm.round()}, ${fix.barCount}Φ${section.barDiaMm.round()}'
                        '  →  ${tr('carries')} ${fix.momentCapacityKNm.toStringAsFixed(1)} kN·m '
                        '· ${tr('utilisation')} ${fix.utilisation.toStringAsFixed(2)}'
                        ' · ${tr('margin')} ${((1 - fix.utilisation) * 100).toStringAsFixed(1)}%',
                  )
                else
                  _Line(
                    text: tr(
                      'Nothing on the grid tried brings it inside: the axial itself is over.',
                    ),
                  ),
                const SizedBox(height: 6),
                for (final o in [
                  ...options.where((o) => o.kind == 'steel').take(2),
                  ...options.where((o) => o.kind == 'section').take(2),
                ])
                  _Line(
                    text:
                        '· ${o.kind == 'steel' ? tr('steel') : tr('section')} '
                        '${o.bMm.round()}×${o.hMm.round()} ${o.barCount}Φ'
                        '  ${o.inside ? tr('inside at') : tr('still outside at')} '
                        '${o.utilisation.toStringAsFixed(2)}× ${tr('capacity')}',
                    small: true,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---- the biaxial panel ----------------------------------------------------

class _BiaxialPanel extends StatelessWidget {
  const _BiaxialPanel({
    required this.group,
    required this.config,
    required this.curve,
  });

  final ColumnGroupResult group;
  final ColumnsConfig config;
  final ColumnInteractionCurve curve;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final contour = BiaxialContour.of(group, config);
    final badge = demandWords(
      DemandReadout(
        inside: contour.inside,
        measured: DemandMeasure.moment,
        utilisation: contour.utilisation,
        overPct: contour.outsidePct,
      ),
      utilisation: contour.utilisation,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Key(
                    label: 'Mx/M0',
                    value: contour.ratioX.toStringAsFixed(3),
                  ),
                  const SizedBox(width: 14),
                  _Key(
                    label: 'My/M0',
                    value: contour.ratioY.toStringAsFixed(3),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _Verdict(inside: contour.inside, text: badge),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 0.95,
                child: CustomPaint(
                  painter: BiaxialPainter(palette: p, contour: contour),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    'M0x ${contour.m0xKNm.toStringAsFixed(1)} kN·m  ·  '
                    'M0y ${contour.m0yKNm.toStringAsFixed(1)} kN·m  ·  '
                    'β ${contour.beta.toStringAsFixed(3)}',
              ),
              _Line(
                text:
                    '${tr('utilisation')} ${contour.utilisation.toStringAsFixed(3)}'
                    '  ·  ${tr('the chord is the biaxial check; the row is governed by')} '
                    '${group.axialUtil >= group.bendingUtil ? tr('the axial') : tr('this chord')}',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---- the painters ---------------------------------------------------------

class InteractionPainter extends CustomPainter {
  InteractionPainter({
    required this.palette,
    required this.curve,
    required this.mKNm,
    required this.nKN,
    required this.rawMKNm,
    required this.rawNKN,
    required this.inside,
  });

  final SheetPalette palette;
  final ColumnInteractionCurve curve;
  final double mKNm, nKN, rawMKNm, rawNKN;
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 44.0, padB = 30.0, padT = 10.0, padR = 12.0;
    final w = size.width - padL - padR;
    final h = size.height - padB - padT;
    if (w <= 0 || h <= 0) return;

    final maxM = math.max(
      curve.peakMomentKNm,
      math.max(mKNm, rawMKNm) * 1.08,
    );
    final maxN = math.max(curve.axialCapacityKN, nKN) * 1.08;
    final minN = math.min(0.0, curve.pureTensionKN);

    double x(double m) => padL + w * (maxM <= 0 ? 0 : m / maxM);
    double y(double n) => padT + h * (1 - (n - minN) / (maxN - minN));

    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 0.6;
    final axis = Paint()
      ..color = palette.mutedDeep
      ..strokeWidth = 1.0;

    // Grid, five divisions each way.
    for (var i = 0; i <= 5; i++) {
      final xx = padL + w * i / 5;
      canvas.drawLine(Offset(xx, padT), Offset(xx, padT + h), grid);
      final yy = padT + h * i / 5;
      canvas.drawLine(Offset(padL, yy), Offset(padL + w, yy), grid);
    }
    // Axes: the moment axis at N = 0, the axial axis at M = 0.
    canvas.drawLine(Offset(padL, y(0)), Offset(padL + w, y(0)), axis);
    canvas.drawLine(Offset(padL, padT), Offset(padL, padT + h), axis);

    // The curve, filled under it, so "inside" reads as inside a shape.
    final path = Path();
    var first = true;
    for (final pt in curve.points) {
      final o = Offset(x(pt.mKNm), y(pt.nKN));
      if (first) {
        path.moveTo(o.dx, o.dy);
        first = false;
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    final fill = Path.from(path)
      ..lineTo(padL, y(0))
      ..close();
    canvas.drawPath(
      fill,
      Paint()..color = palette.brand.withValues(alpha: 0.10),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // The load contour: the axial he is carrying, and the moment the section
    // carries at it.
    final capAtN = curve.momentCapacityAt(nKN);
    final contour = Paint()
      ..color = palette.review
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(padL, y(nKN)), Offset(x(capAtN), y(nKN)), contour);
    canvas.drawCircle(
      Offset(x(capAtN), y(nKN)),
      3,
      Paint()..color = palette.review,
    );

    // The raw demand, lighter and hollow: shown, not judged.
    final rawPaint = Paint()
      ..color = palette.inkSoft.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(Offset(x(rawMKNm), y(rawNKN)), 4, rawPaint);

    // The design point.
    final pt = Offset(x(mKNm), y(nKN));
    canvas.drawCircle(
      pt,
      5.5,
      Paint()..color = inside ? palette.pass : palette.fail,
    );
    canvas.drawCircle(
      pt,
      5.5,
      Paint()
        ..color = palette.ground
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    _label(canvas, 'M (kN·m)', Offset(padL + w - 46, padT + h + 14));
    _label(canvas, 'N (kN)', Offset(padL + 2, padT - 8));
    _label(
      canvas,
      curve.axialCapacityKN.toStringAsFixed(0),
      Offset(2, y(curve.axialCapacityKN) - 6),
    );
    _label(
      canvas,
      maxM.toStringAsFixed(0),
      Offset(padL + w - 20, y(0) + 3),
    );
  }

  void _label(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontSize: 8.5,
          color: palette.muted,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(InteractionPainter old) =>
      old.curve != curve ||
      old.mKNm != mKNm ||
      old.nKN != nKN ||
      old.rawMKNm != rawMKNm ||
      old.rawNKN != rawNKN ||
      old.inside != inside;
}

class BiaxialPainter extends CustomPainter {
  BiaxialPainter({required this.palette, required this.contour});

  final SheetPalette palette;
  final BiaxialContour contour;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 40.0, padB = 28.0, padT = 10.0, padR = 12.0;
    final w = size.width - padL - padR;
    final h = size.height - padB - padT;
    if (w <= 0 || h <= 0) return;

    // The range has to hold the chord's own end as well as the point, or the
    // chord leaves the frame and reads as a line with no end.
    final maxR = math.max(
      1.15,
      math.max(
        math.max(contour.ratioX, contour.ratioY) * 1.08,
        math.min(contour.contourIntercept, 1.6) * 1.04,
      ),
    );
    double x(double r) => padL + w * r / maxR;
    double y(double r) => padT + h * (1 - r / maxR);

    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 0.6;
    for (var i = 0; i <= 4; i++) {
      final xx = padL + w * i / 4;
      canvas.drawLine(Offset(xx, padT), Offset(xx, padT + h), grid);
      final yy = padT + h * i / 4;
      canvas.drawLine(Offset(padL, yy), Offset(padL + w, yy), grid);
    }
    // Everything below is inside the plot: a chord that runs past the frame is
    // a drawing error, not a big number.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(padL, padT, w, h));
    final axis = Paint()
      ..color = palette.mutedDeep
      ..strokeWidth = 1;
    canvas.drawLine(Offset(padL, padT + h), Offset(padL + w, padT + h), axis);
    canvas.drawLine(Offset(padL, padT), Offset(padL, padT + h), axis);

    // The unity chord, for reference: what a straight sum would allow.
    canvas.drawLine(
      Offset(x(1), y(0)),
      Offset(x(0), y(1)),
      Paint()
        ..color = palette.mutedDeep.withValues(alpha: 0.5)
        ..strokeWidth = 1,
    );

    // The engine's chord.
    final end = contour.contourIntercept;
    final chord = Path()
      ..moveTo(x(contour.majorX ? 1 : end), y(0))
      ..lineTo(x(0), y(contour.majorX ? end : 1));
    canvas.drawPath(
      chord,
      Paint()
        ..color = palette.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final pt = Offset(x(contour.ratioX), y(contour.ratioY));
    canvas.drawCircle(
      pt,
      5.5,
      Paint()..color = contour.inside ? palette.pass : palette.fail,
    );

    void label(String t, Offset at) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 8.5,
            color: palette.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at);
    }

    canvas.restore();
    label('Mx/M0', Offset(padL + w - 36, padT + h + 10));
    label('My/M0', Offset(2, padT - 2));
  }

  @override
  bool shouldRepaint(BiaxialPainter old) => old.contour != contour;
}

// ---- small pieces ---------------------------------------------------------

/// The demand, in words a reader can act on.
///
/// Three cases, and the third is the one that used to print an infinity: above
/// the axial capacity the section has no moment capacity at all, so there is no
/// ratio to take and the only true sentence is that the axial alone is over.
String demandWords(DemandReadout r, {required double utilisation}) {
  final u = utilisation.isFinite ? utilisation.toStringAsFixed(2) : null;
  if (r.inside) {
    return u == null
        ? tr('INSIDE')
        : '${tr('INSIDE')} · ${tr('demand')} $u× ${tr('capacity')}';
  }
  final over = r.overPct.isFinite ? r.overPct.toStringAsFixed(0) : null;
  if (r.axialOnly) {
    return '${tr('OUTSIDE')} · ${tr('the axial alone is')} $u× ${tr('its capacity')}'
        '${over == null ? '' : ' ($over% ${tr('over')})'}';
  }
  if (r.axialGoverns) {
    return '${tr('OUTSIDE')} · ${tr('the axial is')} $u× ${tr('its capacity')}'
        '${over == null ? '' : ' ($over% ${tr('over')})'}';
  }
  return '${tr('OUTSIDE')} · ${tr('demand')} $u× ${tr('capacity')}'
      '${over == null ? '' : ' ($over% ${tr('over')})'}';
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline),
      ),
      child: child,
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 9.5,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: p.muted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: p.ink,
          ),
        ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.inside, required this.text});
  final bool inside;

  /// The whole sentence, built by [demandWords]: a ratio, or the measure that
  /// is over when there is no ratio to take.
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = inside ? p.pass : p.fail;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.text, this.small = false});
  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: small ? 10.5 : 11.5,
          height: 1.45,
          color: context.palette.inkSoft,
        ),
      ),
    );
  }
}

/// A switch that says what it is in the word he will read on the verdict.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: on ? p.review.withValues(alpha: 0.16) : p.card,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: on ? p.review : p.hairline),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 10,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
            color: on ? p.review : p.muted,
          ),
        ),
      ),
    );
  }
}

/// Two bars at a time: a ring is a ring, and an odd bar on a four-face layout
/// is not one.
class _Step extends StatelessWidget {
  const _Step({required this.onMinus, required this.onPlus});

  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget button(String t, VoidCallback? on) => GestureDetector(
      onTap: on,
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.hairline),
        ),
        child: Text(
          t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: on == null ? p.muted : p.ink,
          ),
        ),
      ),
    );
    return Row(
      children: [
        button('−', onMinus),
        const SizedBox(width: 6),
        button('+', onPlus),
      ],
    );
  }
}

/// A number the engine produced, not one he types: shown in the same row of
/// fields so the section reads as one line, and deliberately not editable.
class _ReadOut extends StatelessWidget {
  const _ReadOut({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          height: 34,
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: p.fill.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.hairline),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _EditField extends StatefulWidget {
  const _EditField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  State<_EditField> createState() => _EditFieldState();
}

class _EditFieldState extends State<_EditField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value.toStringAsFixed(0),
  );

  @override
  void didUpdateWidget(_EditField old) {
    super.didUpdateWidget(old);
    // A new column, or the row's own section put back: the field follows.
    if (old.value != widget.value &&
        _c.text != widget.value.toStringAsFixed(0)) {
      _c.text = widget.value.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _commit() {
    final v = double.tryParse(_c.text.trim());
    if (v != null && v > 0) widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 3),
        Focus(
          onFocusChange: (has) {
            if (!has) _commit();
          },
          child: TextField(
            controller: _c,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _commit(),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 13,
              color: p.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              filled: true,
              fillColor: p.ground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: p.hairline),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
