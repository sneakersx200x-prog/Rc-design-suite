import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
<<<<<<< HEAD

=======
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
import 'app_state.dart';
import 'l10n.dart';

import 'beam_line_screen.dart';
import 'building_model.dart';
<<<<<<< HEAD
import 'building_screen.dart';
=======
import 'design/model_3d.dart';
import 'design/polygon_plan.dart';
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
import 'design/rectangle_plan.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'eval/workbook_source.dart';
import 'layout_engine.dart';
import 'layout_screen.dart';
import 'loads_engine.dart';
import 'number_input.dart';
import 'app_route.dart';

// ---- the model, in plan ---------------------------------------------------
// He draws the grid and the app places a column at every intersection, works
// out the area each column carries from the geometry, and puts the load on it.
// His workbook states that area for six of its columns; the number is shown
// beside ours so the geometry is proved rather than asserted.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  // His own grid: three spans of 5 m across, two of 6 m deep on a new project,
  // and every span is his to change. The controllers open on whatever the
  // project already holds, so the screen shows the numbers he saved.
  late final List<TextEditingController> _x;
  late final List<TextEditingController> _y;
  String? _error;
  int _tab = 0;
  // Columns he has tapped off, and the bay he marked as the stair. Both are
  // part of the model he is drawing, not a view setting.
  final Set<String> _off = <String>{};
  (int, int)? _stair;
  bool _markingStair = false;
  late final TextEditingController _floors;
  late final TextEditingController _storey;
  // The sections the drawing uses, in mm, and his to set. They open on the
  // numbers from his own workbook, and nothing is drawn at a size he did not
  // enter.
  late final TextEditingController _columnSide;
  late final TextEditingController _beamWidth;
  late final TextEditingController _slabThickness;

  // A span of 5.0 m is shown as "5", not "5.0": the fields are numbers he
  // reads and retypes, not a formatted report.
  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  @override
  void initState() {
    super.initState();
    // Seeded from constants, this screen showed the demo grid every time it
    // opened, and the first keystroke wrote that grid back over the project he
    // had saved. The grid is read from the project now.
    final m = AppState.instance.model;
    _x = [for (final v in m.xSpans) TextEditingController(text: _fmt(v))];
    _y = [for (final v in m.ySpans) TextEditingController(text: _fmt(v))];
    _floors = TextEditingController(text: '${m.floors}');
    _storey = TextEditingController(text: _fmt(m.storeyHeightM));
    if (m.hasStair) _stair = (m.stairI!, m.stairJ!);
    _columnSide = TextEditingController(text: _fmt(m.columnSideM * 1000));
    _beamWidth = TextEditingController(text: _fmt(m.beamWidthM * 1000));
    _slabThickness = TextEditingController(text: _fmt(m.slabThicknessM * 1000));
  }

  // The loads he typed on the Loads screen, not the workbook's every time, so
  // an edit there reaches the model's design load.
  double get _designLoad =>
      computeLoads(AppState.instance.loadsInputs).ultimate;

  BuildingModel get _model {
<<<<<<< HEAD
    final xs = _x
        .map((c) => parseNumber(c.text) ?? 0)
        .where((v) => v > 0)
        .toList();
    final ys = _y
        .map((c) => parseNumber(c.text) ?? 0)
        .where((v) => v > 0)
        .toList();
    // The app's own model, with the pads the footings engine designed under it,
    // rather than a second model built from these fields. The 3D tab on this
    // screen was drawing a building with no footings because it never asked.
    final appModel = AppState.instance.model;
=======
    final xs = _x.map((c) => double.tryParse(c.text.trim()) ?? 0).where((v) => v > 0).toList();
    final ys = _y.map((c) => double.tryParse(c.text.trim()) ?? 0).where((v) => v > 0).toList();
    final slope = _siteSlope;
<<<<<<< HEAD
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
=======
    final applied = _appliedLayout;
    if (applied != null) {
      return BuildingModel(
        xSpans: xs.isEmpty ? const [5] : xs,
        ySpans: ys.isEmpty ? const [6] : ys,
        designLoadKnm2: _designLoad,
        floors: int.tryParse(_floors.text.trim()) ?? 1,
        storeyHeightM: double.tryParse(_storey.text.trim()) ?? 3.1,
        columnSideM: _designedColumnSideM,
        groundSlopePercent: slope.$1,
        slopeDirectionDeg: slope.$2,
        plotBoundary: applied.boundary,
        openings: _appliedOpenings,
        explicitColumns: applied.columns,
      );
    }
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
    return BuildingModel(
      xSpans: xs.isEmpty ? const [5] : xs,
      ySpans: ys.isEmpty ? const [6] : ys,
      designLoadKnm2: _designLoad,
      floors: int.tryParse(_floors.text.trim()) ?? 1,
<<<<<<< HEAD
      storeyHeightM: parseNumber(_storey.text) ?? 3.1,
      // One height per storey, from the single field while the building has one
      // height: the list is what the project keeps, the field is what he types.
      storeyHeights: List<double>.filled(
        int.tryParse(_floors.text.trim()) ?? 1,
        parseNumber(_storey.text) ?? 3.1,
      ),
      columnSideM: (parseNumber(_columnSide.text) ?? 500) / 1000,
      beamWidthM: (parseNumber(_beamWidth.text) ?? 250) / 1000,
      slabThicknessM: (parseNumber(_slabThickness.text) ?? 140) / 1000,
      footings: appModel.footings,
=======
      storeyHeightM: double.tryParse(_storey.text.trim()) ?? 3.1,
      columnSideM: _designedColumnSideM,
      groundSlopePercent: slope.$1,
      slopeDirectionDeg: slope.$2,
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
    );
  }

  void _add(List<TextEditingController> list, double v) {
    setState(
      () => list.add(
        TextEditingController(
          text: v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _floors.dispose();
    _storey.dispose();
    _columnSide.dispose();
    _beamWidth.dispose();
    _slabThickness.dispose();
    for (final c in [..._x, ..._y]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Every edit to the grid is written to the project as it is typed. The
  /// screen used to keep its spans in its own controllers and never write them
  /// anywhere, so the building he typed existed only until he left the screen -
  /// the same defect he reported as "pages do not save", and the reason the 3D
  /// could not follow him.
  void _record() {
    final m = _model;
    AppState.instance.setGeometry(
      xSpans: m.xSpans,
      ySpans: m.ySpans,
      floors: m.floors,
      storeyHeightM: m.storeyHeightM,
      storeyHeights: m.storeyHeights,
      columnSideM: m.columnSideM,
      beamWidthM: m.beamWidthM,
      slabThicknessM: m.slabThicknessM,
      designLoadKnm2: m.designLoadKnm2,
    );
  }

  /// One section input, in mm: its label over its field, so three of them fit a
  /// 360 dp phone without a second row of words.
  Widget _sectionField(String label, TextEditingController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label (mm)',
        style: MTypeSheet.of(context).item.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 10,
        ),
      ),
      const SizedBox(height: 4),
      TextField(
        controller: c,
        onChanged: (_) => setState(_record),
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: MTypeSheet.of(context).value.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 14,
        ),
        decoration: _fieldDecoration(context.palette),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final m = _model;
    final cols = m.columns;
    return SheetScaffold(
      title: 'Model',
      subtitle: 'GRID / COLUMNS / TRIBUTARY',
      stateWord: trf('{0} COLUMNS', ['${cols.length}']),
      stateColor: MColors.blue500,
      tabs: const ['PLAN', 'ELEMENTS', '3D'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0
          ? _plan(m, cols)
          : _tab == 1
          ? _elements(m)
          : [
              BuildingModelView(model: m),
              const SizedBox(height: 14),
              Text(
                trf(
                  'Drawn as concrete: a box for every column, a box for every beam, a plate for every floor, all placed by the model\'s own coordinates and levels. The beams are {0} x {1} mm, the deepest section the beam engine sized, line by line, from this model\'s own spans and loads{2}. The columns at {3} mm and the slabs at {4} mm are the sections he set on this screen, and the beam width is his too; only the depth is the engine\'s. Turning the model changes nothing in it.',
                  [
                    '${(m.beamWidthM * 1000).toStringAsFixed(0)}',
                    '${(m.beamDepthM * 1000).toStringAsFixed(0)}',
                    m.beamDepthIsProvisional
                        ? ' (no line could be sized, so his workbook\'s provisional 700 mm is drawn and labelled as provisional)'
                        : '',
                    '${(m.columnSideM * 1000).toStringAsFixed(0)}',
                    '${(m.slabThicknessM * 1000).toStringAsFixed(0)}',
                  ],
                ),
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  height: 1.5,
                ),
              ),
            ],
    );
  }

  List<Widget> _elements(BuildingModel m) {
    final lines = m.beamLines;
    final panels = m.panels;
    return [
      SectionLabel('SLAB PANELS', trailing: '${panels.length} · from the grid'),
      const SizedBox(height: 4),
      for (final p in panels.take(6))
        _ElementRow(
          id: p.id,
          title:
              '${sizePair((p.x1 - p.x0).toStringAsFixed(1), (p.y1 - p.y0).toStringAsFixed(1))} m',
          detail:
              '${p.areaM2.toStringAsFixed(2)} m²  ·  ${p.loadKN.toStringAsFixed(1)} kN on the panel',
          value: p.loadKN.toStringAsFixed(1),
          unit: 'kN',
        ),
      if (panels.length > 6)
        Text(
          'and ${panels.length - 6} more panels',
          style: MTypeSheet.of(context).meta.copyWith(fontFamily: 'Manrope'),
        ),
      const SizedBox(height: 20),
      SectionLabel(
        'BEAM LINES',
        trailing: '${lines.length} · tap one for its diagrams',
      ),
      const SizedBox(height: 4),
      for (final line in lines)
        _ElementRow(
          id: 'B${lines.indexOf(line) + 1}',
          title:
              '${line.axis} · ${line.beams.length} span'
              '${line.beams.length == 1 ? '' : 's'} '
              '${line.beams.map((b) => b.spanM.toStringAsFixed(1)).join(' + ')} m',
          // wL²/8 is a simple-span estimate and nothing more. A continuous beam
          // is governed by its support moment, so this number is labelled for
          // what it is and is never used as a design value.
          detail:
              'tributary ${line.beams.first.tributaryWidthM.toStringAsFixed(2)} m  ·  '
              'wL²/8 = ${line.beams.first.simpleMomentKNm.toStringAsFixed(1)} kN·m, a simple-span estimate only',
          value: line.lineLoadKNm.toStringAsFixed(2),
          unit: 'kN/m',
          onTap: () => Navigator.of(
            context,
          ).push(appRoute<void>((_) => BeamLineScreen(line: line, model: m))),
        ),
    ];
  }

  void _setTotal(bool across, double metres) {
    final list = across ? _x : _y;
    final current = list
        .map((c) => double.tryParse(c.text.trim()) ?? 0)
        .where((v) => v > 0)
        .toList();
    if (current.isEmpty || metres <= 0) return;
    final total = current.fold<double>(0, (a, b) => a + b);
    setState(() {
      for (var i = 0; i < list.length; i++) {
        list[i].text = (current[i] * metres / total).toStringAsFixed(2);
      }
    });
  }

  /// The empty-model path: take the plot, get a suggested grid, and put its
  /// spans into this screen's own X and Y lists. Only a grid that is a plain
  /// rectangle on the axes comes back at all; the suggestion screen says so
  /// itself when it does not.
  Future<void> _suggestGrid() async {
    final s = await Navigator.of(context).push<LayoutSuggestion>(
      MaterialPageRoute<LayoutSuggestion>(builder: (_) => const LayoutScreen()),
    );
    if (s == null || !mounted) return;
    // A grid turned 90 degrees is the same grid with the two axes swapped.
    final acrossX = s.angleDeg.abs() < 45;
    final xs = acrossX ? s.baysU : s.baysV;
    final ys = acrossX ? s.baysV : s.baysU;
    setState(() {
      _applySpans(_x, xs);
      _applySpans(_y, ys);
    });
    // What was taken is recorded, so the model can say where its grid came
    // from. It is written once, here, on his tap: nothing re-applies a
    // suggestion over a grid he has since edited.
    AppState.instance.touch('layout', 'appliedSpans', [...xs, ...ys].join(','));
    AppState.instance.touch('layout', 'appliedColumns', s.columnCount);
    AppState.instance.touch('layout', 'appliedAt', DateTime.now().toIso8601String());
    // The plot and the columns themselves, so a shape the spans cannot express
    // still reaches the model: an L, a triangle, a grid turned off the axes.
    AppState.instance.touch('layout', 'appliedBoundary',
        [for (final p in s.boundary) '${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)}'].join(';'));
    AppState.instance.touch('layout', 'appliedColumnList',
        [for (final c in s.columns) '${c.at.x.toStringAsFixed(3)},${c.at.y.toStringAsFixed(3)},${c.tributaryM2.toStringAsFixed(3)},${c.kind}'].join(';'));
    AppState.instance.touch('layout', 'appliedRotated', s.fitsModelGrid ? 0 : 1);
  }

  void _applySpans(List<TextEditingController> list, List<double> spans) {
    final dropped = <TextEditingController>[];
    while (list.length > spans.length) {
      dropped.add(list.removeLast());
    }
    while (list.length < spans.length) {
      list.add(TextEditingController());
    }
    for (var i = 0; i < spans.length; i++) {
      list[i].text = spans[i].toStringAsFixed(2);
    }
    // The fields holding these are gone by the end of this frame; disposing them
    // any earlier would pull a controller out from under a live TextField.
    if (dropped.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final c in dropped) {
          c.dispose();
        }
      });
    }
  }

  /// The widest column the project has designed, m. His workbook's 500 mm is
  /// only the fallback: a project that has sized its columns is drawn at the
  /// size those columns are, and a suggestion never overwrites them.
  double get _designedColumnSideM {
    final m = AppState.instance.project?.modules['columns'];
    var side = 0.0;
    if (m != null) {
      for (final e in m.entries) {
        final v = e.value;
        if (v is num && (e.key.endsWith(':b') || e.key.endsWith(':h'))) {
          side = math.max(side, v.toDouble());
        }
      }
    }
    return side > 0 ? side / 1000 : 0.50;
  }

  /// The grid the site layout put into the project, when one has been taken.
  ({List<SitePoint> boundary, List<ColumnNode> columns})? get _appliedLayout {
    final b = AppState.instance.text('layout', 'appliedBoundary', '');
    final c = AppState.instance.text('layout', 'appliedColumnList', '');
    if (b.isEmpty || c.isEmpty) return null;
    final boundary = <SitePoint>[];
    for (final chunk in b.split(';')) {
      final p = chunk.split(',');
      if (p.length != 2) continue;
      final x = double.tryParse(p[0]), y = double.tryParse(p[1]);
      if (x == null || y == null) continue;
      boundary.add(SitePoint(x, y));
    }
    final columns = <ColumnNode>[];
    var k = 1;
    for (final chunk in c.split(';')) {
      final p = chunk.split(',');
      if (p.length != 4) continue;
      final x = double.tryParse(p[0]), y = double.tryParse(p[1]), area = double.tryParse(p[2]);
      if (x == null || y == null || area == null) continue;
      columns.add(ColumnNode(
        id: 'C${k++}',
        i: 0,
        j: 0,
        xM: x,
        yM: y,
        tributaryM2: area,
        kind: p[3],
      ));
    }
    if (boundary.length < 3 || columns.isEmpty) return null;
    return (boundary: boundary, columns: columns);
  }

  /// The openings the site layout carried, as polygons.
  List<List<SitePoint>> get _appliedOpenings {
    final raw = AppState.instance.text('layout', 'appliedOpenings', '');
    if (raw.isEmpty) return const [];
    final out = <List<SitePoint>>[];
    for (final one in raw.split('|')) {
      final poly = <SitePoint>[];
      for (final chunk in one.split(';')) {
        final f = chunk.split(',');
        if (f.length != 2) continue;
        final x = double.tryParse(f[0]), y = double.tryParse(f[1]);
        if (x == null || y == null) continue;
        poly.add(SitePoint(x, y));
      }
      if (poly.length >= 3) out.add(poly);
    }
    return out;
  }

  /// The fall the site layout was given, so the bases on this screen step the
  /// way the plot does. Zero when no site has been entered.
  (double, double) get _siteSlope {
    final s = double.tryParse(AppState.instance.text('layout', 'slope', '')) ?? 0;
    final d = double.tryParse(AppState.instance.text('layout', 'slopeDir', '')) ?? 0;
    return (s, d);
  }

  List<Widget> _plan(BuildingModel m, List<ColumnNode> cols) {
    final live = m.columns
        .where((c) => !_off.contains('${c.i},${c.j}'))
        .toList();
    final removed = m.columns.length - live.length;
    return [
<<<<<<< HEAD
<<<<<<< HEAD
      // The grid is the only place the size is set. The rectangle is what
      // the grid adds up to, printed as a value rather than offered as a
      // second field: two writable controls for one dimension is how a
      // building comes out as one he did not draw.
      SectionLabel(
        'THE RECTANGLE',
        trailing:
            '${m.widthM.toStringAsFixed(2)} x ${m.depthM.toStringAsFixed(2)} m',
      ),
      const SizedBox(height: 6),
      Text(
        trf(
          'Derived from the grid below: {0} bays across {1} = {2} m, and {3} deep {4} = {5} m. Change the grid to change the building; this line follows it.',
          [
            '${m.xSpans.length}',
            m.xSpans.map((v) => v.toStringAsFixed(2)).join(' + '),
            m.widthM.toStringAsFixed(2),
            '${m.ySpans.length}',
            m.ySpans.map((v) => v.toStringAsFixed(2)).join(' + '),
            m.depthM.toStringAsFixed(2),
          ],
        ),
        style: MTypeSheet.of(context).item.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 10.5,
        ),
      ),
      const SizedBox(height: 12),
      RectanglePlan(
        model: m,
        off: _off,
        stairBay: _stair,
        markingStair: _markingStair,
        onToggleColumn: (i, j) => setState(() {
          final k = '$i,$j';
          _off.contains(k) ? _off.remove(k) : _off.add(k);
        }),
        onTapBay: (i, j) => setState(() {
          // The bay he marks is part of the project, not a decoration of this
          // screen: it is saved, and the drawing shows an opening there. Tapping
          // the same bay again takes the mark off, because a mark he cannot undo
          // is worse than no mark.
          final same = _stair == (i, j);
          _stair = same ? null : (i, j);
          AppState.instance.setGeometry(
            xSpans: _model.xSpans,
            ySpans: _model.ySpans,
            floors: _model.floors,
            storeyHeightM: _model.storeyHeightM,
            designLoadKnm2: _model.designLoadKnm2,
            stair: _stair == null
                ? const <double>[]
                : <double>[_stair!.$1.toDouble(), _stair!.$2.toDouble()],
          );
        }),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
=======
        SectionLabel('THE RECTANGLE', trailing: '${m.widthM.toStringAsFixed(2)} x ${m.depthM.toStringAsFixed(2)} m'),
=======
        SectionLabel(
          m.plotBoundary == null ? 'THE RECTANGLE' : 'THE PLOT',
          trailing: m.plotBoundary == null
              ? '${m.widthM.toStringAsFixed(2)} x ${m.depthM.toStringAsFixed(2)} m'
              : 'bounding ${m.widthM.toStringAsFixed(2)} x ${m.depthM.toStringAsFixed(2)} m  ·  ${m.plotBoundary!.length} corners',
        ),
>>>>>>> 0bdfab9 (Model and layout: name the plot, drop the schedule line, and take an opening)
        const SizedBox(height: 8),
        if (m.plotBoundary == null) Row(children: [
          SizedBox(width: 52, child: Text('Width', style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11))),
          SizedBox(
            width: 74,
            child: TextField(
              controller: TextEditingController(text: m.widthM.toStringAsFixed(2)),
              onSubmitted: (v) => _setTotal(true, double.tryParse(v) ?? 0),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 14),
              decoration: _fieldDecoration(),
            ),
          ),
          Text('m', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
          const SizedBox(width: 18),
          SizedBox(width: 52, child: Text('Depth', style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11))),
          SizedBox(
            width: 74,
            child: TextField(
              controller: TextEditingController(text: m.depthM.toStringAsFixed(2)),
              onSubmitted: (v) => _setTotal(false, double.tryParse(v) ?? 0),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 14),
              decoration: _fieldDecoration(),
            ),
          ),
          Text('m', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
        ]),
        const SizedBox(height: 12),
        if (m.plotBoundary != null)
          Container(
            height: 300,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Sheet.p.fill.withValues(alpha: 0.03),
              border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.10)),
            ),
            padding: const EdgeInsets.all(8),
            child: PolygonPlan(model: m),
          )
        else
          RectanglePlan(
            model: m,
            off: _off,
            stairBay: _stair,
            markingStair: _markingStair,
            onToggleColumn: (i, j) => setState(() {
              final k = '$i,$j';
              _off.contains(k) ? _off.remove(k) : _off.add(k);
            }),
            onTapBay: (i, j) => setState(() => _stair = (i, j)),
          ),
        const SizedBox(height: 8),
        if (m.plotBoundary == null) Row(children: [
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
          OutlinedButton(
            onPressed: () => setState(() => _markingStair = !_markingStair),
            style: OutlinedButton.styleFrom(
              foregroundColor: _markingStair
                  ? MColors.blue500
                  : const Color(0xFF9FB2C7),
              side: BorderSide(
                color: _markingStair
                    ? MColors.blue500
                    : const Color(0xFF2E4257),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 30),
            ),
            child: Text(
              _markingStair
                  ? tr('TAP A BAY FOR THE STAIR')
                  : tr('MARK THE STAIR'),
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9.5,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(
                'Tap an intersection to take a column off, tap it again to put it back.',
              ),
              style: MTypeSheet.of(context).meta
                  .copyWith(fontFamily: 'Manrope'),
            ),
          ),
        ],
      ),
      if (removed > 0) ...[
        const SizedBox(height: 8),
        Text(
          '$removed column${removed == 1 ? '' : 's'} taken off. The area each one carried is not carried by '
          'anything else in this model: in the structure a beam spans to the next column, and the beam engine '
          'does not redistribute that load yet. It is listed here rather than added to a neighbour, because a '
          'redistributed number would be an assumption.',
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            height: 1.45,
            color: context.palette.fail,
          ),
        ),
      ],
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: _suggestGrid,
          style: OutlinedButton.styleFrom(
            foregroundColor: MColors.blue500,
            side: BorderSide(color: MColors.blue500.withValues(alpha: 0.55)),
            padding: const EdgeInsets.symmetric(vertical: 11),
          ),
          child: Text(
            tr('Suggest a grid from the plot'),
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      SectionLabel('THE GRID', trailing: 'spans in metres'),
      const SizedBox(height: 8),
      _SpanRow(
        label: tr('X spans'),
        controllers: _x,
        onAdd: () => _add(_x, 5),
        onChanged: () => setState(_record),
      ),
      const SizedBox(height: 8),
      _SpanRow(
        label: tr('Y spans'),
        controllers: _y,
        onAdd: () => _add(_y, 6),
        onChanged: () => setState(_record),
      ),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(
          _error!,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 11,
            color: context.palette.fail,
          ),
        ),
      ],
      const SizedBox(height: 8),
      Row(
        children: [
          SizedBox(
            width: 66,
            child: Text(
              tr('Floors'),
              style: MTypeSheet.of(context).item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
              ),
            ),
          ),
          SizedBox(
            width: 62,
            child: TextField(
              controller: _floors,
              onChanged: (_) => setState(_record),
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: MTypeSheet.of(context).value.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 14,
              ),
              decoration: _fieldDecoration(context.palette),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 96,
            child: Text(
              tr('Storey height'),
              style: MTypeSheet.of(context).item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
              ),
            ),
          ),
          SizedBox(
            width: 62,
            child: TextField(
              controller: _storey,
              onChanged: (_) => setState(_record),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: MTypeSheet.of(context).value.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 14,
              ),
              decoration: _fieldDecoration(context.palette),
            ),
          ),
          const SizedBox(width: 6),
<<<<<<< HEAD
          Text(
            tr('m'),
            style: MTypeSheet.of(context).unit.copyWith(fontFamily: 'Manrope'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      // The sections, in mm, as he states them in his own workbook. They are
      // inputs: the drawing may not choose a column size for him.
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: _sectionField(tr('Column'), _columnSide)),
          const SizedBox(width: 8),
          Expanded(child: _sectionField(tr('Beam'), _beamWidth)),
          const SizedBox(width: 8),
          Expanded(child: _sectionField(tr('Slab'), _slabThickness)),
        ],
      ),
      const SizedBox(height: 18),
      Container(
        height: 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.palette.fill.withValues(alpha: 0.03),
          border: Border.all(
            color: context.palette.fill.withValues(alpha: 0.10),
          ),
        ),
<<<<<<< HEAD
        padding: const EdgeInsets.all(14),
        child: CustomPaint(
          painter: _PlanPainter(m, context.palette),
          child: const SizedBox.expand(),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        '${sizePair(m.widthM.toStringAsFixed(1), m.depthM.toStringAsFixed(1))} m  ·  ${m.planAreaM2.toStringAsFixed(1)} m² plan  ·  '
        '${m.floors} floors ${m.storeysDiffer ? "at ${m.heightsM.map((h) => h.toStringAsFixed(1)).join(" / ")}" : "at ${m.storeyHeightM.toStringAsFixed(1)}"} m = ${m.heightM.toStringAsFixed(1)} m  ·  '
        'design load ${m.designLoadKnm2.toStringAsFixed(3)} kN/m²',
        style: MTypeSheet.of(context).meta.copyWith(fontFamily: 'Manrope'),
      ),
      const SizedBox(height: 20),
      SectionLabel('WHAT EACH COLUMN CARRIES', trailing: 'OWN ENGINE'),
      const SizedBox(height: 4),
      for (final c in cols)
        _ColumnRow(
          c: c,
          perFloor: m.loadPerFloorOn(c),
          base: m.loadAtBaseOn(c),
          floors: m.floors,
        ),
      const SizedBox(height: 8),
      Text(
        'Tributary areas sum to ${cols.fold(0.0, (a, c) => a + c.tributaryM2).toStringAsFixed(2)} m² against a plan of ${m.planAreaM2.toStringAsFixed(2)} m².',
        style: MTypeSheet.of(context).meta.copyWith(fontFamily: 'Manrope'),
      ),
    ];
=======
=======
          Text('m', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
        ]),
        const SizedBox(height: 18),
        // The grid drawn over the plot, for a rectangle. A polygon plot already
        // has its own plan above, drawn as the plot it is.
        if (m.plotBoundary == null)
          Container(
            height: 260,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Sheet.p.fill.withValues(alpha: 0.03),
              border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.10)),
            ),
            padding: const EdgeInsets.all(14),
            child: CustomPaint(painter: _PlanPainter(m), child: const SizedBox.expand()),
          ),
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
        const SizedBox(height: 10),
        Text('${m.plotBoundary == null ? '' : 'bounding '}${sizePair(m.widthM.toStringAsFixed(1), m.depthM.toStringAsFixed(1))} m  ·  '
            '${m.plotBoundary == null ? 'plan' : 'plot'} ${m.planAreaM2.toStringAsFixed(1)} m²  ·  '
            '${m.floors} floors at ${m.storeyHeightM.toStringAsFixed(1)} m = ${m.heightM.toStringAsFixed(1)} m  ·  '
            'design load ${m.designLoadKnm2.toStringAsFixed(3)} kN/m² (factored own weight + live, from the Loads '
            'screen)',
            style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope')),
        const SizedBox(height: 20),
        SectionLabel('WHAT EACH COLUMN CARRIES', trailing: 'OWN ENGINE'),
        const SizedBox(height: 4),
        for (final c in cols)
          _ColumnRow(
            c: c,
            perFloor: m.loadPerFloorOn(c),
            base: m.loadAtBaseOn(c),
            floors: m.floors,
            levelM: m.baseLevelBelowHighestOn(c),
          ),
        const SizedBox(height: 8),
        Text('Tributary areas sum to ${cols.fold(0.0, (a, c) => a + c.tributaryM2).toStringAsFixed(2)} m² against a plan of ${m.planAreaM2.toStringAsFixed(2)} m².',
            style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope')),
      ];
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
  }
}

class _ElementRow extends StatelessWidget {
  const _ElementRow({
    required this.id,
    required this.title,
    required this.detail,
    required this.value,
    required this.unit,
    this.onTap,
  });
  final String id, title, detail, value, unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  id,
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                value,
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 15,
                ),
              ),
              SizedBox(
                width: 44,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    unit,
                    style: MTypeSheet.of(context).unit
                        .copyWith(fontFamily: 'Manrope'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            style: MTypeSheet.of(context).meta.copyWith(fontFamily: 'Manrope'),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: [
          Expanded(child: row),
          const Icon(Icons.chevron_right, size: 16, color: Color(0xFF5E7186)),
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration(SheetPalette p) => InputDecoration(
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(vertical: 8),
  filled: true,
  fillColor: p.fill.withValues(alpha: 0.05),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
  ),
);

class _SpanRow extends StatelessWidget {
  const _SpanRow({
    required this.label,
    required this.controllers,
    required this.onAdd,
    required this.onChanged,
  });
  final String label;
  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    return Row(
      children: [
=======
    // A grid can have more bays than fit across the screen; the row scrolls
    // rather than overflowing.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
      SizedBox(
        width: 66,
        child: Text(label, style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11)),
      ),
      for (var i = 0; i < controllers.length; i++) ...[
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
        SizedBox(
          width: 66,
          child: Text(
            label,
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
            ),
          ),
        ),
        for (var i = 0; i < controllers.length; i++) ...[
          SizedBox(
            width: 62,
            child: TextField(
              controller: controllers[i],
              onChanged: (_) => onChanged(),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: MTypeSheet.of(context).value.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 14,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                filled: true,
                fillColor: context.palette.fill.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: context.palette.fill.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        IconButton(
          onPressed: onAdd,
          icon: Icon(Icons.add, size: 16, color: context.palette.muted),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
        ),
      ],
<<<<<<< HEAD
=======
      IconButton(
        onPressed: onAdd,
        icon: Icon(Icons.add, size: 16, color: Sheet.p.muted),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      ),
    ]),
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
    );
  }
}

class _ColumnRow extends StatelessWidget {
  const _ColumnRow({
    required this.c,
    required this.perFloor,
    required this.base,
    required this.floors,
<<<<<<< HEAD
=======
    this.levelM = 0,
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
  });
  final ColumnNode c;
  final double perFloor;
  final double base;
  final int floors;

  /// How far this column's base sits below the highest ground point, m.
  final double levelM;

  @override
  Widget build(BuildContext context) {
    // The workbook's own schedule is only a comparison when the workbook is
    // open; on an empty model it compares against a building that has nothing to
    // do with this one, so it is not shown at all.
    final his = WorkbookFiles.current == null ? null : BuildingModel.scheduleAreaM2[c.id];
    final differs = his != null && (his - c.tributaryM2).abs() > 1e-9;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  c.id,
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 14,
                    color: context.palette.ink,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${c.kind}  ·  ${c.tributaryM2.toStringAsFixed(2)} m²',
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                base.toStringAsFixed(1),
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 16,
                ),
              ),
              SizedBox(
                width: 40,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    tr('kN'),
                    style: MTypeSheet.of(context).unit
                        .copyWith(fontFamily: 'Manrope'),
                  ),
                ),
              ),
            ],
          ),
<<<<<<< HEAD
          const SizedBox(height: 3),
          Text(
            '$floors floors × ${perFloor.toStringAsFixed(1)} kN, so ${base.toStringAsFixed(1)} kN at the base',
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              color: const Color(0xFF8CA0B8),
=======
          Expanded(
            child: Text(
                '${c.kind}  ·  ${c.tributaryM2.toStringAsFixed(2)} m²'
                '${levelM < -0.005 ? '  ·  base −${levelM.abs().toStringAsFixed(2)} m' : ''}',
                style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11)),
          ),
          Text(base.toStringAsFixed(1),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 16)),
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text('kN', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
>>>>>>> 4c72313 (Model: take the suggested grid with its levels and its column sizes)
            ),
          ),
<<<<<<< HEAD
          const SizedBox(height: 2),
          Text(
            his == null
                ? 'his schedule names no ${c.id}'
                : differs
                ? 'his schedule says ${his.toStringAsFixed(2)} m² for ${c.id}'
                : 'his schedule says the same: ${his.toStringAsFixed(2)} m²',
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              color: differs
                  ? context.palette.review
                  : context.palette.mutedDeep,
            ),
          ),
        ],
      ),
=======
        ]),
        const SizedBox(height: 3),
        Text(
          '$floors floors × ${perFloor.toStringAsFixed(1)} kN, so ${base.toStringAsFixed(1)} kN at the base',
          style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], color: const Color(0xFF8CA0B8)),
        ),
        const SizedBox(height: 2),
        // The comparison is made where the open workbook lists this column, and
        // nowhere else: a column it does not list is simply not compared, rather
        // than reported as missing from a schedule that was never about it.
        if (his != null)
          Text(
            differs
                ? 'workbook: ${his.toStringAsFixed(2)} m² for ${c.id}'
                : 'workbook: the same, ${his.toStringAsFixed(2)} m²',
            style: MTypeSheet.meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                color: differs ? Sheet.p.review : Sheet.p.mutedDeep),
          ),
      ]),
>>>>>>> e213604 (Model: an irregular plot transfers and is drawn as the plot it is)
    );
  }
}

/// The plan's ink, in one place.
///
/// The plan is a drawing, not a panel: its grid, its panel fill and its column
/// marks all have to come from the same palette or the drawing keeps a dark
/// page's colour on a light one. Nothing here is a fixed hex.
class _PlanInk {
  const _PlanInk({
    required this.grid,
    required this.panel,
    required this.node,
    required this.ring,
  });

  final Color grid, panel, node, ring;

  factory _PlanInk.of(SheetPalette p) => _PlanInk(
    // The brand blue carries the grid in both themes; the light theme's is the
    // darker one, so the lines read on paper without being redrawn.
    grid: p.brand.withValues(
      alpha: p.brightness == Brightness.light ? 0.65 : 0.55,
    ),
    // A tint of the grid, not a surface colour: the panels are the page with a
    // little ink in it, never a filled block.
    panel: p.brand.withValues(
      alpha: p.brightness == Brightness.light ? 0.05 : 0.07,
    ),
    node: p.ink,
    ring: p.ground,
  );
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.m, this.pal);
  final BuildingModel m;

  /// The palette the plan is drawn in, handed in by the widget that builds
  /// it: a painter has no context to read one from.
  final SheetPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final xs = m.xLines, ys = m.yLines;
    final w = m.widthM, d = m.depthM;
    final scale = (size.width - 24) / (w > d ? w : d);
    final ox = (size.width - w * scale) / 2;
    final oy = (size.height - d * scale) / 2;

    Offset at(double x, double y) =>
        Offset(ox + x * scale, oy + (d - y) * scale);

    // Every colour on the plan is decided here, once, from the page palette.
    // The fill used to be context.palette.fill at 5 percent, which is the dark theme's
    // surface colour: on paper the drawing was a solid navy block with white
    // dots in it. One place, derived from the palette, is the same rule the 3D
    // viewport follows, so a theme change cannot leave the drawing behind.
    final ink = _PlanInk.of(pal);
    final line = Paint()
      ..color = ink.grid
      ..strokeWidth = 1;
    final slab = Paint()
      ..color = ink.panel
      ..style = PaintingStyle.fill;

    // The panels between grid lines.
    for (var i = 0; i < xs.length - 1; i++) {
      for (var j = 0; j < ys.length - 1; j++) {
        final r = Rect.fromPoints(at(xs[i], ys[j]), at(xs[i + 1], ys[j + 1]));
        canvas.drawRect(r, slab);
      }
    }
    for (final x in xs) {
      canvas.drawLine(at(x, 0), at(x, d), line);
    }
    for (final y in ys) {
      canvas.drawLine(at(0, y), at(w, y), line);
    }

    final node = Paint()..color = ink.node;
    final ring = Paint()
      // The ring is the page showing through the node, so it is the palette's
      // ground: a paper gap on a light plan, a navy one on a dark plan.
      ..color = ink.ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final c in m.columns) {
      final p = at(c.xM, c.yM);
      canvas.drawCircle(p, 5, node);
      canvas.drawCircle(p, 5, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _PlanPainter old) => true;
}
