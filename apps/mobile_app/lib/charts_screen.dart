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

import 'equation_rows.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'project_reads.dart';
import 'beam_interaction.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'charts_design_iso.dart';
import 'column_engine.dart';
import 'column_interaction.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'wall_engine.dart';
import 'walls_store.dart';
import 'wall_interaction.dart';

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

  /// True while the design is on its isolate. The screen paints its waiting
  /// line until it lands; it never designs in front of the reader.
  bool _designing = true;

  /// The what-if ring. Off by default: the room shows his design. On, it draws
  /// the section with a ring he picks, and every number it prints carries the
  /// word WHAT-IF so it can never be read as the design's own.
  bool _whatIf = false;
  int? _whatIfBars;

  /// The axial the finger is on, in kN, or null when the diagram is not being
  /// touched. The diagram is a tool: touching it reads the curve at that axial.
  double? _probeN;

  /// The project's beam lines and their designs, computed once when the room
  /// opens: the same pass the beams screen runs, so a point here is that beam.
  ProjectRead<BuildingModel>? _beamModelRead;
  BuildingModel get _beamModel =>
      (_beamModelRead ??= ProjectRead<BuildingModel>(
        () => widget.model ?? AppState.instance.model,
      ))();

  ProjectRead<List<BeamLine>>? _beamLinesRead;
  List<BeamLine> get _beamLines => (_beamLinesRead ??=
      ProjectRead<List<BeamLine>>(() => _beamModel.beamLines))();

  /// A line with no design load is absent, and the chart says why instead of
  /// plotting a curve for a beam nobody designed.
  ProjectRead<List<BeamLineDesign>>? _beamDesignsRead;
  List<BeamLineDesign> get _beamDesigns =>
      (_beamDesignsRead ??= ProjectRead<List<BeamLineDesign>>(
        () => [
          for (final l in _beamLines)
            if (designBeamLineWithLoads(_beamModel, l) case final d?) d,
        ],
      ))();
  int _beamRow = 0;

  /// The axial the Mx–My contours are drawn at, as a fraction of the section's
  /// axial capacity. 0.5 opens on a contour a reader can see; the design axial
  /// is on the same picture as its own point, so the two are never confused.
  double _biaxialN = 0.5;

  /// Which steel the beam chart is drawn for. The engine sizes two: the bottom
  /// for the sagging moment and the top for the hogging, at two different
  /// effective depths. Drawing one and hiding the other would hide the one that
  /// governs.
  bool _beamTop = false;

  /// The project's walls, the same list the walls screen designs.
  ProjectRead<List<WallInput>>? _wallsRead;
  List<WallInput> get _walls => (_wallsRead ??= ProjectRead<List<WallInput>>(
    () => projectWalls() ?? const <WallInput>[],
  ))();

  /// The wall constants the walls screen designs with.
  ProjectRead<WallConfig?>? _wallConfigRead;
  WallConfig? get _wallConfig =>
      (_wallConfigRead ??= ProjectRead<WallConfig?>(wallConfigFromAppState))();
  int _wallRow = 0;

  /// The design, which is only ever read after it has landed: `build` returns
  /// its waiting line while it is null.
  ColumnConvergence get convergence => _convergence!;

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
    if (b != null && b > 0)
      AppState.instance.touch('columns', '${_group.code}:b', b);
    if (h != null && h > 0)
      AppState.instance.touch('columns', '${_group.code}:h', h);
    setState(() {});
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      _designOffThread();
    });
  }

  /// The design before anything he typed, which is where the override keys
  /// come from. Reading them off [design] would ask for the design to build
  /// itself to find out what to build.
  ///
  /// It carries the project's grade and steel, because [ColumnsConfig] has no
  /// defaults for them on purpose: built on a bare config the engine refuses the
  /// whole building, this design came back with no groups, and the override map
  /// built from it was empty however many sections he typed. The chart drew the
  /// section the engine sized and ignored his number, which is the failure the
  /// charts test was written for.
  // The project's config, cover and geometry included: a chart drawn on the
  // engine's own 25 mm cover and five 3.0 m storeys is a chart of another
  // building, and it disagreed with the column screen beside it.
  /// What he typed on this screen and on the columns screen: one set of
  /// overrides, so the section on the chart is the section in the design.
  Map<String, double> get _overrides {
    // The keys he typed, read from the project itself. This used to design the
    // building once to learn the group codes, which was a second design on the
    // UI thread before the real one: the module already holds the keys, and a
    // key with no positive number in it is not an override.
    final out = <String, double>{};
    final modules = AppState.instance.project?.modules['columns'];
    if (modules == null) return out;
    for (final k in modules.keys) {
      final v = AppState.instance.number('columns', k, 0);
      if (v > 0) out[k] = v;
    }
    return out;
  }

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
      fcu: c.fcu!,
      fy: c.fy!,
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
      _designOffThread();
    });
  }

  @override
  void initState() {
    super.initState();
    // The design leaves the thread the screen draws on. Before this it ran in
    // `build` through the `convergence` getter, so opening the room designed
    // every column group on the UI thread - and `pumpAndSettle` in a test never
    // settled, which is what a frozen frame looks like from the outside.
    _designOffThread();
  }

  Future<void> _designOffThread() async {
    final model = widget.model ?? AppState.instance.model;
    final config = ColumnsConfig(
      fcu: materialsFromAppState().fcu,
      fy: materialsFromAppState().fy,
    );
    final overrides = _overrides;
    ColumnConvergence? design;
    try {
      // A design that never comes back is a screen that never stops saying
      // "designing" - the freeze this change was meant to remove, wearing a
      // progress line. Eight seconds is longer than any design here takes and
      // short enough that he is not left looking at it.
      await warmChartsDesign(
        model,
        overrides: overrides,
        config: config,
      ).timeout(const Duration(seconds: 8));
      design = chartsDesignFor(model, overrides: overrides, config: config);
    } catch (_) {
      // An isolate that cannot be started, or a design that throws, must not
      // leave the room on its waiting line for ever: it designs here instead,
      // which is what the room did before, and the reader gets a chart late
      // rather than never.
      design = convergeColumns(model, overrides: overrides, config: config);
    }
    if (!mounted) return;
    setState(() {
      _convergence = design;
      _designing = false;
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
    // The design is being made on its own isolate: the room paints its heading
    // and says so, instead of holding the frame while every column group is
    // designed.
    if (_designing || _convergence == null) {
      return SheetScaffold(
        title: tr('Charts'),
        subtitle: tr('CHARTS / INTERACTION'),
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          Text(
            tr('Designing the column groups...'),
            style: TextStyle(color: context.palette.muted, height: 1.5),
          ),
        ],
      );
    }
    // No design, no chart. A project with no loads has no column design, and
    // this screen indexes the group list: it used to throw a RangeError on the
    // first frame of a project he had just made. It names the missing input
    // instead.
    if (design.groups.isEmpty) {
      final model = widget.model ?? AppState.instance.model;
      return SheetScaffold(
        title: tr('Charts'),
        subtitle: tr('CHARTS / INTERACTION'),
        // Nothing is computed on this branch, so it claims no state: a chip
        // here would be a word about a number that does not exist.
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          Text(
            'No column is designed: '
            '${model.designLoadMissing ?? "the design has no groups"}. '
            'Enter the loads on the Loads screen and the chart draws the '
            'column it designs.',
            style: TextStyle(color: context.palette.review, height: 1.5),
          ),
        ],
      );
    }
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
      // 'COLUMN' and not 'COLUMN M–N': four tabs on a 360 dp phone at 1.5 text
      // leave about ninety points each, and the longer label came out as
      // 'COLUMN…'. The axes are named on the chart itself.
      tabs: [tr('COLUMN'), tr('BIAXIAL'), tr('BEAMS'), tr('WALLS')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        if (_tab < 2)
          _Line(
            text:
                '${g.code}  ·  ${g.bMm.round()}×${g.hMm.round()} mm'
                '  ·  ${g.barLayout}  ·  ${tr('group')} ${g.group}',
          ),
        if (_tab < 2)
          _Line(
            // Two models, each named. The row's own check is the engine's
            // bilinear one; the curve reads the same demand against the section's
            // real diagram. When they disagree the screen says which is which
            // instead of printing one and hiding the other.
            text:
                '${tr('the row checks')} ${engineU.toStringAsFixed(3)}'
                ' (${tr('governed by')} ${axialGoverns ? tr('the axial') : tr('the biaxial chord')})'
                '  ·  ${_whatIf ? 'WHAT-IF ' : ''}${tr('the curve reads')} ${read.utilisation.toStringAsFixed(3)}'
                ' (${read.axialOnly
                    ? tr('the axial alone')
                    : read.axialGoverns
                    ? tr('the axial')
                    : tr('the moment')})'
                '  ·  ${tr('biaxial chord')} ${g.bendingUtil.toStringAsFixed(3)}',
          ),
        if (_whatIf && _tab < 2)
          _Line(
            text:
                'WHAT-IF · ${tr('the curve is drawn for')} '
                '${g.bMm.round()}×${g.hMm.round()} mm ${_section.barCount}Φ${g.barDiaMm.round()}'
                '  ·  ${tr('the row is')} ${g.bMm.round()}×${g.hMm.round()} mm '
                '${g.barLayout} (${engineU.toStringAsFixed(3)})',
            small: true,
          ),
        if (_tab < 2) ...[
          const SizedBox(height: 8),
          _ColumnPicker(
            groups: design.groups,
            selected: _row,
            onPick: (i) => setState(() => _row = i),
          ),
        ],
        const SizedBox(height: 12),
        if (_tab == 0)
          _MnPanel(
            group: g,
            curve: c,
            config: design.config,
            section: _section,
            read: read,
            steel: SteelLimit(
              // The ceiling is the row's own: the engine sets it from the
              // column's position, and this reads it rather than deciding it.
              // The floor is the engine's own minimum on the actual section.
              pct: _section.steelAreaMm2 / _section.grossAreaMm2 * 100,
              maxPct: g.steelMaxPct,
              type: g.type,
              // The code's minimum on the actual section: 0.80%, since the
              // required section is taken as the actual one.
              minPct: design.config.muMin * 100,
            ),
            whatIf: _whatIf,
            onWhatIf: (on) => setState(() {
              _whatIf = on;
              _whatIfBars ??= g.barCount;
            }),
            onWhatIfBars: (n) => setState(() => _whatIfBars = n),
            probeN: _probeN,
            onProbe: (v) => setState(() => _probeN = v),
            onB: (v) => _setSection(b: v),
            onH: (v) => _setSection(h: v),
            onReset: _reset,
          )
        else if (_tab == 1)
          _BiaxialPanel(
            group: g,
            config: design.config,
            curve: c,
            section: _section,
            nFraction: _biaxialN,
            onNFraction: (f) => setState(() => _biaxialN = f),
          )
        else if (_tab == 3)
          _WallsPanel(
            walls: _walls,
            config: _wallConfig,
            selected: _wallRow,
            onPick: (i) => setState(() => _wallRow = i),
          )
        else
          _BeamsPanel(
            lines: _beamLines,
            designs: _beamDesigns,
            selected: _beamRow,
            top: _beamTop,
            onTop: (t) => setState(() => _beamTop = t),
            onPick: (i) => setState(() => _beamRow = i),
          ),
      ],
    );
  }
}

// ---- the column picker ----------------------------------------------------

/// How much of the strip's edge is faded out. A chip that does not fit whole
/// fades into the edge instead of being cut: a chip reading "24-G2 350×350"
/// where the column is C4-G2 is a screen telling him the wrong name.
const double kColumnChipFade = 24;

class _ColumnPicker extends StatefulWidget {
  const _ColumnPicker({
    required this.groups,
    required this.selected,
    required this.onPick,
  });

  final List<ColumnGroupResult> groups;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  State<_ColumnPicker> createState() => _ColumnPickerState();
}

class _ColumnPickerState extends State<_ColumnPicker> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _keys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSelected());
  }

  @override
  void didUpdateWidget(_ColumnPicker old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showSelected());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  TextStyle _style(BuildContext context, int i) {
    final p = context.palette;
    final on = i == widget.selected;
    final g = widget.groups[i];
    final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
    final edge = DemandBand.of(u).isEdge;
    return TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 11,
      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
      color: on ? p.brand : (edge ? (u >= 1.0 ? p.fail : p.review) : p.inkSoft),
    );
  }

  /// The chip the header is talking about has to be on screen, whole, and no
  /// chip beside it may be cut in the middle of its own name: a strip parked at
  /// its start showed three chips he could tap and none of them the one the
  /// chart was drawn for, and a strip scrolled by a finger cut the chip on the
  /// edge into "24-G2" where the column is C4-G2.
  ///
  /// The strip stops on a chip boundary and picks the boundary that fills the
  /// width best, so the chip on the left starts whole and the one on the right
  /// is either whole or inside the fade. The widths come from the chips' own
  /// boxes, because the box is what he sees.
  void _showSelected() {
    if (!mounted || !_scroll.hasClients) return;
    final n = widget.groups.length;
    final boxes = <RenderBox>[];
    for (var i = 0; i < n; i++) {
      final box = _keys[i]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      boxes.add(box);
    }
    if (boxes.length != n) return;
    // Every chip's left edge and width in the strip's content coordinates. The
    // first chip sits at the strip's own start padding.
    final left = <double>[];
    final width = <double>[];
    final first = boxes.first.localToGlobal(Offset.zero).dx;
    for (final b in boxes) {
      left.add(12 + (b.localToGlobal(Offset.zero).dx - first));
      width.add(b.size.width);
    }
    final viewport = _scroll.position.viewportDimension;
    if (viewport <= 0) return;
    final maxOffset = _scroll.position.maxScrollExtent;

    var bestStart = 0;
    var bestFill = -1.0;
    var bestCentre = double.infinity;
    for (var k = 0; k <= widget.selected; k++) {
      var end = k;
      while (end + 1 < n &&
          left[end + 1] + width[end + 1] - left[k] <= viewport) {
        end++;
      }
      if (end < widget.selected) continue;
      if (left[k] > maxOffset + 0.5) continue;
      final fill = left[end] + width[end] - left[k];
      final centre = (left[k] + left[end] + width[end]) / 2;
      final want = (left[widget.selected] + width[widget.selected] / 2);
      final off = (centre - want).abs();
      if (fill > bestFill + 0.5 ||
          (fill > bestFill - 0.5 && off < bestCentre)) {
        bestStart = k;
        bestFill = fill;
        bestCentre = off;
      }
    }
    // The last chip's boundary can sit past the furthest the strip scrolls. Then
    // there is no boundary to stop on and the strip goes to its end, where the
    // last chips are whole.
    final target = bestFill < 0
        ? maxOffset
        : left[bestStart].clamp(0.0, maxOffset);
    if ((_scroll.offset - target).abs() > 0.5) _scroll.jumpTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 40,
      // A chip that does not fit whole fades into the edge rather than being
      // cut, so the part on screen never reads as a different name.
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) {
          final stop = rect.width <= 0
              ? 0.0
              : (kColumnChipFade / rect.width).clamp(0.0, 0.45);
          return LinearGradient(
            colors: const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            stops: [0, stop, 1 - stop, 1],
          ).createShader(rect);
        },
        // Every chip is built, not only the ones on screen: a lazy list has no
        // box for a chip it has not reached yet, and the strip has to be able
        // to scroll to a chip it cannot see.
        child: SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          // Padding at both ends so the first and last chips can be scrolled
          // clear of the edge instead of living half under it.
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (var i = 0; i < widget.groups.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Builder(
                  builder: (context) {
                    final on = i == widget.selected;
                    final g = widget.groups[i];
                    final u = g.axialUtil > g.bendingUtil
                        ? g.axialUtil
                        : g.bendingUtil;
                    final edge = DemandBand.of(u).isEdge;
                    return GestureDetector(
                      onTap: () => widget.onPick(i),
                      child: Container(
                        key: _keys.putIfAbsent(i, () => GlobalKey()),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: on ? p.brand.withValues(alpha: 0.16) : p.card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: on
                                ? p.brand
                                : (edge
                                      ? (u >= 1.0 ? p.fail : p.review)
                                      : p.hairline),
                            width: on ? 1.6 : 1,
                          ),
                        ),
                        child: Text(
                          '${g.code}  ${g.bMm.round()}×${g.hMm.round()}',
                          style: _style(context, i),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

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
    required this.probeN,
    required this.onProbe,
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

  /// The axial a finger is on, and where to report a new one.
  final double? probeN;
  final ValueChanged<double?> onProbe;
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
    final inside = read.inside && !steel.over && !steel.under;
    // Three different failures, three different words and colours: the force
    // does not fit (OUTSIDE), the ring is over the code's ceiling
    // (UNBUILDABLE), or the ring is under the code's floor (UNDER-MINIMUM).
    // Reading one as another sends him to fix the wrong thing.
    final badge = steel.over
        ? '${whatIf ? 'WHAT-IF · ' : ''}${tr('UNBUILDABLE')} · ${steel.sentence}'
        : steel.under
        ? '${whatIf ? 'WHAT-IF · ' : ''}${tr('UNDER-MINIMUM')} · ${steel.minSentence}'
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
            maxSteelPct: group.steelMaxPct,
          );
    // Only a change that carries the force *and* can be built is offered as
    // the way out.
    // Cheapest first, and the ones that would not work last: the order answers
    // the question the list is there for.
    final ranked = rankOptions(options);
    final fix = options
        .where((o) => o.works)
        .cast<InteractionOption?>()
        .firstWhere((o) => o != null, orElse: () => null);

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
                child: _Verdict(
                  inside: inside,
                  band: inside
                      ? DemandBand.of(read.utilisation)
                      : DemandBand.outside,
                  text: badge,
                  // Two different failures, two different words and colours:
                  // a section that cannot carry the force is OUTSIDE; a ring
                  // the code does not allow is UNBUILDABLE. Reading one as the
                  // other sends him to fix the wrong thing.
                  steel: steel.over || steel.under,
                ),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 0.95,
                child: LayoutBuilder(
                  builder: (context, cons) {
                    final geo = InteractionGeometry(
                      size: Size(cons.maxWidth, cons.maxHeight),
                      curve: curve,
                      mKNm: mEq,
                      nKN: n,
                      rawMKNm: rawM,
                      rawNKN: rawN,
                    );
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => onProbe(geo.nAt(d.localPosition.dy)),
                      onHorizontalDragUpdate: (d) =>
                          onProbe(geo.nAt(d.localPosition.dy)),
                      onHorizontalDragEnd: (_) {},
                      onLongPressEnd: (_) => onProbe(null),
                      child: CustomPaint(
                        key: const ValueKey('mn-chart'),
                        painter: InteractionPainter(
                          palette: p,
                          curve: curve,
                          mKNm: mEq,
                          nKN: n,
                          rawMKNm: rawM,
                          rawNKN: rawN,
                          // The point is drawn on the M-N curve, so its colour
                          // is that curve's own verdict. The row's check, which
                          // also weighs the biaxial chord, is a different
                          // reading and it is printed in the header above: a
                          // point painted OUTSIDE on a curve that contains it
                          // says the drawing and the sentence disagree.
                          inside: curve.contains(mEq, n),
                          probeN: probeN,
                        ),
                      ),
                    );
                  },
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
                          '${tr('axial capacity')} ${curve.axialCapacityKN.toStringAsFixed(1)} kN  ·  '
                          'Eq 4-12-a, p. 4-11',
              ),
              _Line(
                text:
                    '${tr('Raw demand')}: M ${rawM.toStringAsFixed(1)} kN·m, '
                    'N ${rawN.toStringAsFixed(1)} kN  ·  ${tr('shown, not used for the verdict')}',
              ),
              _Line(
                // The margin, in the units of each axis, on the two measures
                // the verdict is read on: how much axial is left, how much
                // moment is left.
                text:
                    '${tr('margin')}: '
                    '${tr('axial')} ${(curve.axialCapacityKN - n).toStringAsFixed(1)} kN'
                    ' (${(n / curve.axialCapacityKN).toStringAsFixed(3)} ${tr('used')})'
                    '  ·  ${tr('moment')} ${(capAtN - mEq).toStringAsFixed(1)} kN·m'
                    ' (${capAtN <= 1e-9 ? '-' : (mEq / capAtN).toStringAsFixed(3)} ${tr('used')})',
              ),
              _Line(
                // Which limit the diagram is read against, in the three words
                // that decide a column: the steel ceiling, the steel floor, or
                // balanced bending. A curve that does not say which one governs
                // is a drawing, not a tool.
                text: steel.over
                    ? '${tr('the diagram is bounded by')} ${tr('the maximum steel')} '
                          '(${steel.maxPct.toStringAsFixed(0)}%, cl. 6-4-7-b, p.6-55)'
                    : steel.under
                    ? '${tr('the diagram is bounded by')} ${tr('the minimum steel')} '
                          '(${steel.minPct.toStringAsFixed(2)}%, cl. 6-4-7(a), p.6-55)'
                    : '${tr('the diagram is bounded by')} ${tr('balanced bending')}'
                          '  ·  N_bal ${curve.balanced.nKN.toStringAsFixed(1)} kN'
                          '  ·  M_bal ${curve.balanced.mKNm.toStringAsFixed(1)} kN·m'
                          '  ·  c_bal ${curve.balanced.cMm.toStringAsFixed(1)} mm'
                          '  ·  ε_y ${curve.balanced.steelStrain.toStringAsFixed(5)}',
              ),
              if (!steel.over && !steel.under)
                _Line(
                  text: n >= curve.balanced.nKN
                      ? '${tr('the point is above the balanced axial')}: '
                            '${tr('the concrete crushes before the steel yields')}'
                      : '${tr('the point is below the balanced axial')}: '
                            '${tr('the steel yields before the concrete crushes')}',
                  small: true,
                ),
              if (probeN != null)
                _Line(
                  // What the finger is on, read off the same curve that was
                  // drawn: the moment the section carries at that axial.
                  text:
                      '${tr('probe')}: ${tr('at')} N ${probeN!.toStringAsFixed(1)} kN '
                      '${tr('the section carries')} '
                      '${curve.momentCapacityAt(probeN!).toStringAsFixed(1)} kN·m'
                      '  ·  ${probeN! > curve.axialCapacityKN ? tr('above the axial capacity') : tr('on the curve')}'
                      '  ·  ${tr('tap the diagram to read it, long-press to clear')}',
                ),
              _Line(
                // The first thing he will ask: why does the point not move when
                // the steel does. It does not, because the point is the load the
                // frame delivers; the steel moves the curve under it.
                text: tr(
                  'The point is the demand from the frame: it does not move when the steel '
                  'changes. What moves with the steel is the curve, the capacity at that axial, '
                  'the margin and the verdict.',
                ),
                small: true,
              ),
              _Line(
                text:
                    '${tr('the curve')}: ${curve.points.length} ${tr('points')}'
                    '  ·  M 0…${curve.peakMomentKNm.toStringAsFixed(1)} kN·m'
                    '  ·  N ${curve.pureTensionKN.toStringAsFixed(1)}…'
                    '${curve.axialCapacityKN.toStringAsFixed(1)} kN'
                    '  ·  ${tr('units: kN·m across, kN up')}',
                small: true,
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
        _EquationsCard(
          title: tr('THE EQUATIONS BEHIND THIS CHART'),
          note: tr(
            'The moment is printed once, as the diagram\'s own read at this axial: '
            'the closed form at the solved depth comes to a different last digit, '
            'and two numbers for one state on one screen is worse than one number read off the drawing.',
          ),
          rows: [
            ...columnDiagramRows(curve: curve, mKNm: mEq, nKN: n),
            steelCeilingRow(steelPct: steel.pct, maxPct: steel.maxPct),
            steelMinimumRow(
              steelPct: steel.pct,
              minPct: steel.minPct,
              grossAreaMm2: section.grossAreaMm2,
            ),
          ],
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
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10,
                  letterSpacing: track(1.6),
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
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              _SteelBar(steel: steel),
              const SizedBox(height: 6),
              if (whatIf)
                _Line(
                  // A ring he tries on is not a design: the engine sizes the
                  // steel, and nothing here is written into the project.
                  text: tr(
                    'WHAT-IF is not a design: the engine sizes the steel from the section and '
                    'the load. This ring shows what a different ring would do, and nothing here '
                    'is written into the design.',
                  ),
                  small: true,
                ),
              _Line(
                text:
                    '${tr('the steel ceiling')}: ${group.steelMaxPct.toStringAsFixed(0)}% '
                    '(${SteelLimit.positionWord(group.type)} column)  ·  '
                    'ECP ${SteelLimit.page}, cl. ${SteelLimit.clause}',
                small: true,
              ),
              // The paragraph gets the full width and the link sits under it:
              // side by side, the sentence breaks into five short lines around
              // a button, which reads as a broken card.
              _Line(
                text:
                    '${whatIf ? 'WHAT-IF ' : ''}${tr('ring')}: ${section.barCount}Φ${section.barDiaMm.round()}'
                    '  ·  ${tr('steel')} ${(section.steelAreaMm2 / section.grossAreaMm2 * 100).toStringAsFixed(2)}%'
                    '  ·  ${tr('the ring is the engine\'s, from this section and this load')}',
              ),
              if (whatIf)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: onReset,
                    style: TextButton.styleFrom(
                      // 4.5:1 against the card, not the brand's own tint: the
                      // link is read, not decorated.
                      foregroundColor: p.brand,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(tr('Back to the row')),
                  ),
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
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
                        ' · ${tr('margin')} ${((1 - fix.utilisation) * 100).toStringAsFixed(1)}%'
                        ' · ${tr('steel')} ${fix.steelPct.toStringAsFixed(2)}% '
                        '(${tr('under')} ${fix.maxSteelPct.toStringAsFixed(0)}%)',
                  )
                else
                  _Line(
                    text: tr(
                      'Nothing on the grid tried brings it inside: the axial itself is over.',
                    ),
                  ),
                const SizedBox(height: 6),
                for (var i = 0; i < ranked.length; i++)
                  _Line(
                    // The nearest one is the first, and it says so: the list is
                    // ordered by what each change spends, so the answer to
                    // "which is nearer" is the top row, not a judgement the
                    // reader has to make by comparing four lines.
                    text:
                        '${i == 0 && ranked[i].works ? '◆ ${tr('NEAREST')} · ' : '· '}'
                        '${ranked[i].kind == 'steel' ? tr('steel') : tr('section')} '
                        '${ranked[i].bMm.round()}×${ranked[i].hMm.round()} ${ranked[i].barCount}Φ'
                        ' · ${ranked[i].kind == 'steel' ? tr('more steel') : tr('more concrete')} '
                        '${(ranked[i].cost * 100).toStringAsFixed(0)}%'
                        ' · ${tr('steel')} ${ranked[i].steelPct.toStringAsFixed(2)}%'
                        '  ${ranked[i].steelOverMax
                            ? '${tr('over')} ${ranked[i].maxSteelPct.toStringAsFixed(0)}% ${tr('maximum, not a solution')}'
                            : ranked[i].inside
                            ? tr('inside at')
                            : tr('still outside at')}'
                        '${ranked[i].steelOverMax ? '' : ' ${ranked[i].utilisation.toStringAsFixed(2)}× ${tr('capacity')}'}',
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
    required this.section,
    required this.nFraction,
    required this.onNFraction,
  });

  final ColumnGroupResult group;
  final ColumnsConfig config;
  final ColumnInteractionCurve curve;
  final ColumnSectionInput section;

  /// Where the contours are drawn, as a fraction of the axial capacity.
  final double nFraction;
  final ValueChanged<double> onNFraction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final contour = BiaxialContour.of(group, config);
    final cap = curve.axialCapacityKN;
    // The reference is the design axial's own contour: every other contour is
    // divided by the same two numbers, so the picture is one ratio space and
    // the design point keeps its place as the axial slider moves.
    final reference = biaxialContourAtN(section, group.puKN);
    final refX = reference.m0xKNm > 1e-9 ? reference.m0xKNm : 1.0;
    final refY = reference.m0yKNm > 1e-9 ? reference.m0yKNm : 1.0;
    const fractions = [0.0, 0.1, 0.3, 0.5, 0.7, 0.9];
    final contours = <_NContour>[
      for (final f in fractions)
        () {
          final c = biaxialContourAtN(section, cap * f);
          return _NContour(
            label: 'N = ${(cap * f).round()}',
            selected: (f - nFraction).abs() < 1e-9,
            points: [for (final p in c.points) (p.$1 / refX, p.$2 / refY)],
          );
        }(),
    ];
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
                child: _Verdict(
                  inside: contour.inside,
                  band: DemandBand.of(contour.utilisation),
                  text: badge,
                ),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 0.95,
                child: CustomPaint(
                  painter: BiaxialPainter(
                    palette: p,
                    contour: contour,
                    contours: contours,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    'M0x ${contour.m0xKNm.toStringAsFixed(1)} kN·m  ·  '
                    'M0y ${contour.m0yKNm.toStringAsFixed(1)} kN·m  ·  '
                    'β ${contour.beta.toStringAsFixed(3)}',
              ),
              const SizedBox(height: 8),
              SectionLabel(
                tr('CONTOURS AT A FIXED AXIAL'),
                trailing: tr('tap one'),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: fractions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final f = fractions[i];
                    final on = (f - nFraction).abs() < 1e-9;
                    return GestureDetector(
                      onTap: () => onNFraction(f),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: on ? p.brand.withValues(alpha: 0.16) : p.card,
                          border: Border.all(color: on ? p.brand : p.hairline),
                        ),
                        child: Text(
                          'N = ${(cap * f).round()} kN',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                            fontSize: 10,
                            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                            color: on ? p.brand : p.inkSoft,
                          ),
                        ),
                      ),
                    );
                  },
                ),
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
        const SizedBox(height: 12),
        _EquationsCard(
          title: tr('THE EQUATIONS BEHIND THIS CHART'),
          rows: biaxialRows(
            contour: contour,
            bMm: group.bMm,
            hMm: group.hMm,
            fcu: config.fcu!,
          ),
        ),
      ],
    );
  }
}

// ---- the beams ------------------------------------------------------------

class _BeamsPanel extends StatelessWidget {
  const _BeamsPanel({
    required this.lines,
    required this.designs,
    required this.selected,
    required this.top,
    required this.onTop,
    required this.onPick,
  });

  final List<BeamLine> lines;
  final List<BeamLineDesign> designs;
  final int selected;
  final bool top;
  final ValueChanged<bool> onTop;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (lines.isEmpty) {
      return _Card(
        child: _Line(text: tr('No beam lines in this project yet.')),
      );
    }
    final line = lines[selected];
    final d = designs[selected];
    final flexure = BeamFlexureCurve.of(d.design, d.inputs, top: top);
    final shear = BeamShearCurve.of(d.design, d.inputs);
    final point = flexure.pointFor(d.design, top: top);
    final demandKN =
        d.design.qMPa * d.design.widthMm * d.design.dBottomMm / 1000;
    final atSpacing = shear.capacityKN(d.design.stirrupSpacingMm);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Line(
          text:
              '${line.name}  ·  ${d.design.widthMm.round()}×${d.design.depthMm.round()} mm'
              '  ·  ${tr('sagging')} ${d.design.saggingKNm.toStringAsFixed(1)} kN·m'
              '  ·  ${tr('hogging')} ${d.design.hoggingKNm.toStringAsFixed(1)} kN·m',
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: lines.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final on = i == selected;
              return GestureDetector(
                onTap: () => onPick(i),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: on ? p.brand.withValues(alpha: 0.16) : p.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: on ? p.brand : p.hairline),
                  ),
                  child: Text(
                    lines[i].name,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? p.brand : p.inkSoft,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _Chip(label: tr('SAGGING'), on: !top, onTap: () => onTop(false)),
            const SizedBox(width: 8),
            _Chip(label: tr('HOGGING'), on: top, onTap: () => onTop(true)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${tr('at')} d = ${flexure.depthMm.round()} mm',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  color: p.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Key(
                    label: tr('steel'),
                    value: '${point.asMm2.toStringAsFixed(0)} mm²',
                  ),
                  const SizedBox(width: 14),
                  _Key(
                    label: tr('carries'),
                    value: '${point.momentKNm.toStringAsFixed(1)} kN·m',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _Verdict(
                  inside: point.carries && point.inRange,
                  band: DemandBand.of(point.utilisation),
                  text: () {
                    // The same four words as every other badge on the screen.
                    // This one was still deciding between two on its own, so a
                    // beam at 0.99 read a green INSIDE while the column beside
                    // it read NEAR THE LIMIT.
                    final b = DemandBand.of(point.utilisation);
                    if (!point.carries || !point.inRange) {
                      return point.inRange
                          ? '${b.word} · ${tr('demand')} '
                                '${point.utilisation.toStringAsFixed(2)}× ${tr('capacity')}'
                          : '${tr('OUTSIDE')} · ${tr('steel outside the minimum and maximum')}';
                    }
                    return '${b.word} · ${tr('demand')} '
                        '${point.utilisation.toStringAsFixed(2)}× ${tr('capacity')}'
                        '${b.isEdge ? ' · ${_marginWords(point.utilisation)}' : ''}';
                  }(),
                ),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 1.15,
                child: CustomPaint(
                  painter: BeamFlexurePainter(
                    palette: p,
                    curve: flexure,
                    point: point,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    '${tr('As,min')} ${flexure.asMinMm2.toStringAsFixed(0)} mm²'
                    '  ·  ${tr('the section is full at')} '
                    '${flexure.fullSteelMm2.toStringAsFixed(0)} mm² '
                    '(${flexure.maxMomentKNm.toStringAsFixed(1)} kN·m)',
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
              Row(
                children: [
                  _Key(
                    label: tr('spacing'),
                    value: '${d.design.stirrupSpacingMm.round()} mm',
                  ),
                  const SizedBox(width: 14),
                  _Key(
                    label: tr('carries'),
                    value: '${atSpacing.toStringAsFixed(1)} kN',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _Verdict(
                  inside: atSpacing >= demandKN - 1e-6,
                  band: DemandBand.of(demandKN / atSpacing),
                  text: () {
                    // The shear check is a ratio like the others, so it speaks
                    // the same four words instead of two.
                    final u = demandKN / atSpacing;
                    final b = DemandBand.of(u);
                    return '${b.word} · ${tr('demand')} '
                        '${u.toStringAsFixed(2)}× ${tr('capacity')}'
                        '${b.isEdge ? ' · ${_marginWords(u)}' : ''}';
                  }(),
                ),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 1.15,
                child: CustomPaint(
                  painter: BeamShearPainter(
                    palette: p,
                    curve: shear,
                    spacingMm: d.design.stirrupSpacingMm,
                    demandKN: demandKN,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    '${tr('concrete alone')} ${shear.concreteKN.toStringAsFixed(1)} kN'
                    '  ·  ${tr('ceiling (Eq 4-27)')} ${shear.ceilingKN.toStringAsFixed(1)} kN',
                small: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _EquationsCard(
          title: tr('THE EQUATIONS BEHIND THIS CHART'),
          rows: [
            ...beamFlexureRows(curve: flexure, point: point),
            ...beamShearRows(
              curve: shear,
              demandKN: demandKN,
              spacingMm: d.design.stirrupSpacingMm,
            ),
          ],
        ),
      ],
    );
  }
}

// ---- the walls ------------------------------------------------------------

class _WallsPanel extends StatelessWidget {
  const _WallsPanel({
    required this.walls,
    required this.config,
    required this.selected,
    required this.onPick,
  });

  final List<WallInput> walls;
  final WallConfig? config;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (walls.isEmpty) {
      return _Card(
        child: _Line(
          text: tr(
            'No walls in this project yet: the diagram is the wall\'s, so there is nothing to draw.',
          ),
        ),
      );
    }
    final config = this.config;
    if (config == null) {
      // The grades are the project's: without them there is no wall to draw,
      // and the panel says which input it is waiting for.
      return _Card(
        child: _Line(
          text: trf('No wall is drawn: the project has not entered {0}.', [
            '${materialsFromAppState().unset.join(' and ')}',
          ]),
        ),
      );
    }
    final wall = walls[selected];
    final wi = WallInteraction.of(wall, config);
    final read = wi.demandOf(wall);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Line(
          text:
              '${wall.id}  ·  t ${(wall.t ?? 0).round()} mm  ·  lw ${(wall.length ?? 0).round()} mm'
              '  ·  ${tr('steel')} ${(wall.rhoPct ?? 0).toStringAsFixed(2)}%'
              '  ·  N ${(wall.puKn ?? 0).toStringAsFixed(0)} kN  ·  M ${(wall.m2Knm ?? 0).toStringAsFixed(0)} kN·m',
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: walls.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final on = i == selected;
              return GestureDetector(
                onTap: () => onPick(i),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: on ? p.brand.withValues(alpha: 0.16) : p.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: on ? p.brand : p.hairline),
                  ),
                  child: Text(
                    '${walls[i].id}  ${(walls[i].t ?? 0).round()}×${(walls[i].length ?? 0).round()}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? p.brand : p.inkSoft,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Key(
                    label: tr('M'),
                    value: '${(wall.m2Knm ?? 0).toStringAsFixed(1)} kN·m',
                  ),
                  const SizedBox(width: 14),
                  _Key(
                    label: tr('N'),
                    value: '${(wall.puKn ?? 0).toStringAsFixed(1)} kN',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _Verdict(
                  inside: read.inside,
                  band: DemandBand.of(read.utilisation),
                  text: demandWords(read, utilisation: read.utilisation),
                ),
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 0.95,
                child: CustomPaint(
                  painter: InteractionPainter(
                    palette: p,
                    curve: wi.curve,
                    mKNm: wall.m2Knm ?? 0,
                    nKN: wall.puKn ?? 0,
                    rawMKNm: wall.m2Knm ?? 0,
                    rawNKN: wall.puKn ?? 0,
                    inside: read.inside,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Line(
                text:
                    '${tr('the section carries at this axial')}: '
                    '${wi.curve.momentCapacityAt(wall.puKn ?? 0).toStringAsFixed(1)} kN·m'
                    '  ·  ${tr('axial capacity')} ${wi.curve.axialCapacityKN.toStringAsFixed(1)} kN',
              ),
              _Line(
                text: tr(
                  'That axial capacity is the column section\'s line, not the wall\'s own '
                  'capacity: eq 6-56, which the walls screen runs, is the number to hold a '
                  'wall to for axial load.',
                ),
                small: true,
              ),
              _Line(
                text: tr(
                  'The wall\'s moment route is the column section (cl. 6-4-2 to 6-4-6). '
                  'Shear is not on this diagram: section 6-5 has one clause for it and no screen computes it.',
                ),
                small: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _EquationsCard(
          title: tr('THE EQUATIONS BEHIND THIS CHART'),
          rows: wallDiagramRows(
            wall: wall,
            config: config,
            interaction: wi,
            design: designWall(wall, config),
          ),
        ),
      ],
    );
  }
}

// ---- the painters ---------------------------------------------------------

/// The mapping between the diagram's pixels and its two axes.
///
/// The painter and the touch handler share it, so a touch reads the diagram
/// with the same numbers the drawing was made from - a probe that used its own
/// scale would report a moment the curve never had.
class InteractionGeometry {
  const InteractionGeometry({
    required this.size,
    required this.curve,
    required this.mKNm,
    required this.nKN,
    required this.rawMKNm,
    required this.rawNKN,
  });

  static const double padL = 44, padB = 30, padT = 10, padR = 12;

  final Size size;
  final ColumnInteractionCurve curve;
  final double mKNm, nKN, rawMKNm, rawNKN;

  double get w => size.width - padL - padR;
  double get h => size.height - padB - padT;
  double get maxM =>
      math.max(curve.peakMomentKNm, math.max(mKNm, rawMKNm) * 1.08);
  double get maxN => math.max(curve.axialCapacityKN, nKN) * 1.08;
  double get minN => math.min(0.0, curve.pureTensionKN);

  double x(double m) => padL + w * (maxM <= 0 ? 0 : m / maxM);
  double y(double n) => padT + h * (1 - (n - minN) / (maxN - minN));

  /// The axial under a touch, clamped to the diagram's own range.
  double nAt(double dy) {
    if (h <= 0) return 0;
    final t = ((dy - padT) / h).clamp(0.0, 1.0);
    return minN + (1 - t) * (maxN - minN);
  }
}

class InteractionPainter extends CustomPainter {
  InteractionPainter({
    required this.palette,
    required this.curve,
    required this.mKNm,
    required this.nKN,
    required this.rawMKNm,
    required this.rawNKN,
    required this.inside,
    this.probeN,
  });

  final SheetPalette palette;
  final ColumnInteractionCurve curve;
  final double mKNm, nKN, rawMKNm, rawNKN;
  final bool inside;

  /// The axial a finger is on, if one is: the diagram reads out the moment the
  /// section carries there, on the same curve it drew.
  final double? probeN;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = InteractionGeometry.padL;
    const padT = InteractionGeometry.padT;
    final geo = InteractionGeometry(
      size: size,
      curve: curve,
      mKNm: mKNm,
      nKN: nKN,
      rawMKNm: rawMKNm,
      rawNKN: rawNKN,
    );
    final w = geo.w;
    final h = geo.h;
    if (w <= 0 || h <= 0) return;

    final maxM = geo.maxM;
    final minN = geo.minN;

    double x(double m) => geo.x(m);
    double y(double n) => geo.y(n);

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

    // The balanced boundary: above it the concrete crushes before the steel
    // yields, below it the steel yields first. The diagram is read against this
    // line, so it is drawn on the diagram and not left to the caption.
    final bal = curve.balanced;
    final dash = Paint()
      ..color = palette.mutedDeep.withValues(alpha: 0.8)
      ..strokeWidth = 0.9;
    for (var xx = padL; xx < padL + w; xx += 6) {
      canvas.drawLine(
        Offset(xx, y(bal.nKN)),
        Offset(math.min(xx + 3, padL + w), y(bal.nKN)),
        dash,
      );
    }
    final bo = Offset(x(bal.mKNm), y(bal.nKN));
    final diamond = Path()
      ..moveTo(bo.dx, bo.dy - 4)
      ..lineTo(bo.dx + 4, bo.dy)
      ..lineTo(bo.dx, bo.dy + 4)
      ..lineTo(bo.dx - 4, bo.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = palette.ink);
    // The label sits at the left end of the boundary line, where it cannot
    // collide with the curve's own right edge.
    _label(
      canvas,
      'balanced ${bal.nKN.toStringAsFixed(0)} kN',
      Offset(padL + 6, y(bal.nKN) - 14),
    );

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

    // The probe: a finger on the diagram reads the curve at that axial.
    final pn = probeN;
    if (pn != null) {
      final pm = curve.momentCapacityAt(pn);
      final pp = Paint()
        ..color = palette.ink.withValues(alpha: 0.9)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(padL, y(pn)), Offset(padL + w, y(pn)), pp);
      canvas.drawCircle(Offset(x(pm), y(pn)), 4, Paint()..color = palette.ink);
      _label(
        canvas,
        'N ${pn.toStringAsFixed(0)} → M ${pm.toStringAsFixed(0)}',
        Offset(padL + 6, y(pn) + 3),
      );
    }

    _label(canvas, 'M (kN·m)', Offset(padL + w - 46, padT + h + 14));
    _label(canvas, 'N (kN)', Offset(padL + 2, padT - 8));
    _label(
      canvas,
      curve.axialCapacityKN.toStringAsFixed(0),
      Offset(2, y(curve.axialCapacityKN) - 6),
    );
    _label(canvas, maxM.toStringAsFixed(0), Offset(padL + w - 20, y(0) + 3));
    // The bounds of the drawing, on the axes they belong to: a chart whose
    // range is not on it cannot be read to a number.
    _label(canvas, minN.toStringAsFixed(0), Offset(2, padT + h - 8));
  }

  void _label(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
      old.probeN != probeN ||
      old.inside != inside;
}

class BeamFlexurePainter extends CustomPainter {
  BeamFlexurePainter({
    required this.palette,
    required this.curve,
    required this.point,
  });

  final SheetPalette palette;
  final BeamFlexureCurve curve;
  final BeamPoint point;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 46.0, padB = 28.0, padT = 10.0, padR = 12.0;
    final w = size.width - padL - padR;
    final h = size.height - padB - padT;
    if (w <= 0 || h <= 0) return;

    final maxAs = math.max(curve.fullSteelMm2 * 1.05, point.asMm2 * 1.3);
    final maxMu = curve.maxMomentKNm * 1.05;
    double x(double as) => padL + w * (as / maxAs);
    double y(double mu) => padT + h * (1 - mu / maxMu);

    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 0.6;
    for (var i = 0; i <= 4; i++) {
      final xx = padL + w * i / 4;
      canvas.drawLine(Offset(xx, padT), Offset(xx, padT + h), grid);
      final yy = padT + h * i / 4;
      canvas.drawLine(Offset(padL, yy), Offset(padL + w, yy), grid);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(padL, padT, w, h));

    // The curve, from the minimum steel to the point where the section is full.
    final path = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final as = curve.fullSteelMm2 * i / steps;
      final o = Offset(x(as), y(curve.momentKNm(as)));
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // The minimum steel: the left end of what may be built.
    canvas.drawLine(
      Offset(x(curve.asMinMm2), padT),
      Offset(x(curve.asMinMm2), padT + h),
      Paint()
        ..color = palette.review
        ..strokeWidth = 1,
    );

    // The beam's own steel and the moment it is asked to carry.
    final px = x(point.asMm2);
    final py = y(point.demandKNm);
    canvas.drawLine(
      Offset(padL, py),
      Offset(px, py),
      Paint()
        ..color = palette.mutedDeep
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(
      Offset(px, y(point.momentKNm)),
      5,
      Paint()..color = point.carries ? palette.pass : palette.fail,
    );
    canvas.restore();

    void label(String t, Offset at) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 8.5,
            color: palette.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at);
    }

    label('Mu (kN·m)', Offset(padL + w - 52, padT + h + 12));
    label('As (mm²)', Offset(2, padT - 2));
    label(curve.maxMomentKNm.toStringAsFixed(0), Offset(2, padT + 6));
    label(
      curve.asMinMm2.toStringAsFixed(0),
      Offset(x(curve.asMinMm2) + 2, padT + h - 10),
    );
  }

  @override
  bool shouldRepaint(BeamFlexurePainter old) =>
      old.curve != curve || old.point != point;
}

class BeamShearPainter extends CustomPainter {
  BeamShearPainter({
    required this.palette,
    required this.curve,
    required this.spacingMm,
    required this.demandKN,
  });

  final SheetPalette palette;
  final BeamShearCurve curve;
  final double spacingMm;
  final double demandKN;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 46.0, padB = 28.0, padT = 10.0, padR = 12.0;
    final w = size.width - padL - padR;
    final h = size.height - padB - padT;
    if (w <= 0 || h <= 0) return;

    final maxS = math.max(spacingMm * 1.8, 250.0);
    final maxV = curve.ceilingKN * 1.08;
    double x(double s) => padL + w * (s / maxS);
    double y(double v) => padT + h * (1 - v / maxV);

    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 0.6;
    for (var i = 0; i <= 4; i++) {
      final xx = padL + w * i / 4;
      canvas.drawLine(Offset(xx, padT), Offset(xx, padT + h), grid);
      final yy = padT + h * i / 4;
      canvas.drawLine(Offset(padL, yy), Offset(padL + w, yy), grid);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(padL, padT, w, h));

    final path = Path();
    const steps = 100;
    for (var i = 0; i <= steps; i++) {
      final s = 40 + (maxS - 40) * i / steps;
      final o = Offset(x(s), y(curve.capacityKN(s)));
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // What the concrete carries alone, and the ceiling Eq 4-27 puts on it.
    canvas.drawLine(
      Offset(padL, y(curve.concreteKN)),
      Offset(padL + w, y(curve.concreteKN)),
      Paint()
        ..color = palette.mutedDeep
        ..strokeWidth = 0.8,
    );
    canvas.drawLine(
      Offset(padL, y(curve.ceilingKN)),
      Offset(padL + w, y(curve.ceilingKN)),
      Paint()
        ..color = palette.fail.withValues(alpha: 0.6)
        ..strokeWidth = 0.8,
    );
    // The demand.
    canvas.drawLine(
      Offset(padL, y(demandKN)),
      Offset(padL + w, y(demandKN)),
      Paint()
        ..color = palette.review
        ..strokeWidth = 0.9,
    );
    // The beam's own spacing.
    canvas.drawCircle(
      Offset(x(spacingMm), y(curve.capacityKN(spacingMm))),
      5,
      Paint()
        ..color = curve.capacityKN(spacingMm) >= demandKN
            ? palette.pass
            : palette.fail,
    );
    canvas.restore();

    void label(String t, Offset at) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 8.5,
            color: palette.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at);
    }

    label('V (kN)', Offset(padL + 2, padT - 8));
    label('s (mm)', Offset(padL + w - 34, padT + h + 12));
    label(
      curve.ceilingKN.toStringAsFixed(0),
      Offset(2, y(curve.ceilingKN) - 8),
    );
  }

  @override
  bool shouldRepaint(BeamShearPainter old) =>
      old.curve != curve ||
      old.spacingMm != spacingMm ||
      old.demandKN != demandKN;
}

/// One Mx–My contour at a fixed axial, in the ratio space of the design axial.
class _NContour {
  const _NContour({
    required this.label,
    required this.selected,
    required this.points,
  });
  final String label;
  final bool selected;
  final List<(double, double)> points;
}

class BiaxialPainter extends CustomPainter {
  BiaxialPainter({
    required this.palette,
    required this.contour,
    this.contours = const [],
  });

  final SheetPalette palette;
  final BiaxialContour contour;

  /// The contours at fixed axials, from the code's load-contour method. The
  /// chord below is the straight-line form of the same inequality, so the two
  /// are drawn together: the chord is the check, these are the curves it
  /// approximates.
  final List<_NContour> contours;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 40.0, padB = 28.0, padT = 10.0, padR = 12.0;
    final w = size.width - padL - padR;
    final h = size.height - padB - padT;
    if (w <= 0 || h <= 0) return;

    // The range has to hold the chord's own end as well as the point, or the
    // chord leaves the frame and reads as a line with no end.
    var maxR = math.max(
      1.15,
      math.max(
        math.max(contour.ratioX, contour.ratioY) * 1.08,
        math.min(contour.contourIntercept, 1.6) * 1.04,
      ),
    );
    // A contour at a low axial reaches past the chord: the frame has to hold the
    // whole family, or the lowest one leaves the picture and reads as a line
    // with no end.
    for (final c in contours) {
      for (final p in c.points) {
        maxR = math.max(maxR, math.max(p.$1, p.$2) * 1.04);
      }
    }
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

    // The contours at fixed axials, faint, with the chosen one on top.
    for (final c in contours) {
      if (c.points.length < 2) continue;
      final path = Path()..moveTo(x(c.points.first.$1), y(c.points.first.$2));
      for (final p in c.points.skip(1)) {
        path.lineTo(x(p.$1), y(p.$2));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = c.selected
              ? palette.brand
              : palette.inkSoft.withValues(alpha: 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = c.selected ? 2.0 : 1.0,
      );
      if (c.selected) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${c.label} kN',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: palette.brand,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(padL + 4, padT + 2));
      }
    }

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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
  bool shouldRepaint(BiaxialPainter old) =>
      old.contour != contour ||
      old.contours.length != contours.length ||
      !identical(old.contours, contours);
}

// ---- small pieces ---------------------------------------------------------

/// Where a demand sits, in four bands rather than two.
///
/// The two middle bands are the point. Between 0.95 and 1.00 the section
/// carries the force with almost nothing left over, and between 1.00 and 1.05
/// it misses by less than the spread in the loads it was computed from. A green
/// INSIDE on the first, or a flat OUTSIDE on the second, is the sentence that
/// lets a man walk away from a column with no margin left, so both get their
/// own word and the review colour. The picker on this same screen has treated
/// 0.95 as an edge since it was written; this is the badge agreeing with it.
enum DemandBand {
  inside,
  nearLimit,
  justOutside,
  outside;

  static DemandBand of(double u) {
    if (!u.isFinite) return DemandBand.outside;
    if (u < 0.95) return DemandBand.inside;
    if (u < 1.0) return DemandBand.nearLimit;
    if (u <= 1.05) return DemandBand.justOutside;
    return DemandBand.outside;
  }

  bool get carries => this == DemandBand.inside || this == DemandBand.nearLimit;
  bool get isEdge =>
      this == DemandBand.nearLimit || this == DemandBand.justOutside;

  String get word => switch (this) {
    DemandBand.inside => tr('INSIDE'),
    DemandBand.nearLimit => tr('NEAR THE LIMIT'),
    DemandBand.justOutside => tr('OUTSIDE, MARGINALLY'),
    DemandBand.outside => tr('OUTSIDE'),
  };
}

/// The margin left on the section, in per cent of the capacity, written out
/// rather than left to be read off a ratio: at 0.97 the number that matters is
/// the 3% that is left, not the 0.97.
String _marginWords(double u) {
  if (!u.isFinite) return '';
  if (u < 1.0) {
    return trf('{0}% of the capacity is left', [
      ((1 - u) * 100).toStringAsFixed(1),
    ]);
  }
  return trf('{0}% over the capacity', [((u - 1) * 100).toStringAsFixed(1)]);
}

/// The demand, in words a reader can act on.
///
/// Three cases, and the third is the one that used to print an infinity: above
/// the axial capacity the section has no moment capacity at all, so there is no
/// ratio to take and the only true sentence is that the axial alone is over.
String demandWords(DemandReadout r, {required double utilisation}) {
  final u = utilisation.isFinite ? utilisation.toStringAsFixed(2) : null;
  final band = DemandBand.of(r.utilisation);
  if (r.inside) {
    // A section at 0.97 is not the same sentence as one at 0.60: the first has
    // nothing left over, and the band says so in its own word and its margin.
    if (band == DemandBand.nearLimit) {
      return '${band.word} · ${tr('demand')} $u× ${tr('capacity')}'
          ' · ${_marginWords(r.utilisation)}';
    }
    final word = band.word;
    return u == null ? word : '$word · ${tr('demand')} $u× ${tr('capacity')}';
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
  final word = DemandBand.of(r.utilisation).word;
  return '$word · ${tr('demand')} $u× ${tr('capacity')}'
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            letterSpacing: track(1.2),
            fontWeight: FontWeight.w700,
            color: p.muted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
  const _Verdict({
    required this.inside,
    required this.text,
    this.steel = false,
    this.band,
  });

  /// Kept for the callers that only know inside or outside; [band] wins when
  /// it is given, because the band is the finer answer.
  final bool inside;

  /// Where the demand sits. The two middle bands are drawn as a warning rather
  /// than as a quiet green pass.
  final DemandBand? band;

  /// The failure is the ring, not the capacity.
  final bool steel;

  /// The whole sentence, built by [demandWords]: a ratio, or the measure that
  /// is over when there is no ratio to take.
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final b = band ?? (inside ? DemandBand.inside : DemandBand.outside);
    final color = steel
        ? p.review
        : switch (b) {
            DemandBand.inside => p.pass,
            DemandBand.nearLimit => p.review,
            DemandBand.justOutside => p.fail,
            DemandBand.outside => p.fail,
          };
    // An edge band is not a small note: it gets a heavier fill and a full
    // border, so the eye lands on it before it lands on the number beside it.
    final loud = b.isEdge;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: loud ? 7 : 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: loud ? 0.24 : 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: loud ? 0.95 : 0.5),
          width: loud ? 1.4 : 1.0,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

/// The arithmetic behind the chart above it, one row per equation.
///
/// The symbol and the equation in symbols, the same equation with this
/// project's numbers in it, the number it comes to, and the clause and page it
/// comes from - or the word that says the clause was not checked.
class _EquationsCard extends StatelessWidget {
  const _EquationsCard({required this.title, required this.rows, this.note});

  final String title;
  final List<EquationRow> rows;

  /// A sentence about how the rows were read, where one is needed.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              letterSpacing: track(1.6),
              fontWeight: FontWeight.w700,
              color: p.muted,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10.5,
                height: lineHeight(1.45),
                color: p.inkSoft,
              ),
            ),
          ],
          const SizedBox(height: 10),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${r.symbol} = ${r.equation}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11,
                      height: lineHeight(1.4),
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    '= ${r.substitution}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11,
                      height: lineHeight(1.4),
                      color: p.inkSoft,
                    ),
                  ),
                  Text(
                    '= ${r.result} ${r.unit}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11.5,
                      height: lineHeight(1.4),
                      fontWeight: FontWeight.w800,
                      color: p.brand,
                    ),
                  ),
                  Text(
                    r.source,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 9.5,
                      height: lineHeight(1.4),
                      color: p.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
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
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: small ? 10.5 : 11.5,
          height: lineHeight(1.45),
          color: context.palette.inkSoft,
        ),
      ),
    );
  }
}

/// The steel against its ceiling.
///
/// It is a bar and not a line on the diagram, and that is the honest shape: the
/// diagram's axes are moment and axial, and a steel ratio is a third quantity
/// that neither axis carries. A "4% line" drawn on the moment-axial plane would
/// be a line in the wrong space.
class _SteelBar extends StatelessWidget {
  const _SteelBar({required this.steel});

  final SteelLimit steel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final full = steel.maxPct * 1.35;
    final fill = (steel.pct / full).clamp(0.0, 1.0);
    final mark = (steel.maxPct / full).clamp(0.0, 1.0);
    final color = steel.over ? p.review : p.pass;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) => Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: p.fill.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Container(
                height: 10,
                width: c.maxWidth * fill,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Positioned(
                left: c.maxWidth * mark - 1,
                child: Container(width: 2, height: 14, color: p.ink),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Text(
              '${tr('steel')} ${steel.pct.toStringAsFixed(2)}%',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const Spacer(),
            Text(
              '${tr('ceiling')} ${steel.maxPct.toStringAsFixed(0)}%',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10,
                color: p.muted,
              ),
            ),
          ],
        ),
      ],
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10,
            letterSpacing: track(1.1),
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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

  /// The last number this field handed up, so a field that is built again, or
  /// loses focus twice, does not write the same edit into the project again.
  double? _sent;

  void _commit() {
    final v = double.tryParse(_c.text.trim());
    if (v == null || v <= 0 || v == _sent) return;
    _sent = v;
    widget.onChanged(v);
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
            // A number typed into a field on a phone is committed three ways,
            // because the first one is not always available: the keyboard's own
            // done key, a tap anywhere outside the field, and losing focus. The
            // done key alone lost edits - he types 600, the keyboard closes by
            // the back gesture or by tapping the drawing, and the number is
            // never handed up, so the design keeps the section it had.
            onSubmitted: (_) => _commit(),
            onEditingComplete: _commit,
            onTapOutside: (_) {
              _commit();
              FocusScope.of(context).unfocus();
            },
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
