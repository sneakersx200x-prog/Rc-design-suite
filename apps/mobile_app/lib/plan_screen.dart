import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'l10n.dart';

import 'beam_line_screen.dart';
import 'building_model.dart';
import 'building_screen.dart';
import 'design/polygon_plan.dart';
import 'design/rectangle_plan.dart';
import 'design/site_geometry.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'plan_editor.dart';
import 'plan_draw_section.dart';
import 'plan_editor/plan_doc.dart';
import 'plan_editor/plan_editor_screen.dart';
import 'plan_editor/plan_to_model.dart';
import 'layout_engine.dart';
import 'layout_screen.dart';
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
  State<PlanScreen> createState() => PlanScreenState();
}

/// The selection colour, named once for this screen.
const Color _accent = MColors.selection;

class PlanScreenState extends State<PlanScreen> {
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
  // The plan as he drew it on the drawing sheet. Kept here so leaving the sheet
  // and coming back shows the same drawing, and so the columns he placed can be
  // read as the model's grid.
  PlanDoc _drawn = PlanDoc.empty;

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

  /// The grid the site layout put into the project, when one has been taken.
  /// The boundary is the plot it was drawn on; the columns are the ones it
  /// placed, each with its own coordinate, because a grid on an L or a triangle
  /// is not two lists of spans.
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
      final x = double.tryParse(p[0]),
          y = double.tryParse(p[1]),
          area = double.tryParse(p[2]);
      if (x == null || y == null || area == null) continue;
      columns.add(
        ColumnNode(
          id: 'C${k++}',
          i: 0,
          j: 0,
          xM: x,
          yM: y,
          tributaryM2: area,
          kind: p[3],
        ),
      );
    }
    if (boundary.length < 3 || columns.isEmpty) return null;
    return (boundary: boundary, columns: columns);
  }

  /// The empty-model path: the plot in, a suggested grid out, and his tap is
  /// what writes it into the project. Nothing re-applies a suggestion over a
  /// grid he has since edited, because this is the only place it is written.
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
    AppState.instance.touch('layout', 'appliedSpans', [...xs, ...ys].join(','));
    AppState.instance.touch('layout', 'appliedColumns', s.columnCount);
    AppState.instance.touch(
      'layout',
      'appliedAt',
      DateTime.now().toIso8601String(),
    );
    // The plot and the columns themselves, so a shape the spans cannot express
    // still reaches the model: an L, a triangle, a grid turned off the axes.
    AppState.instance.touch(
      'layout',
      'appliedBoundary',
      [
        for (final p in s.boundary)
          '${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)}',
      ].join(';'),
    );
    AppState.instance.touch(
      'layout',
      'appliedColumnList',
      [
        for (final c in s.columns)
          '${c.at.x.toStringAsFixed(3)},${c.at.y.toStringAsFixed(3)},${c.tributaryM2.toStringAsFixed(3)},${c.kind}',
      ].join(';'),
    );
    AppState.instance.touch(
      'layout',
      'appliedRotated',
      s.fitsModelGrid ? 0 : 1,
    );
  }

  /// One list of spans replaced by another, in the fields he reads them in.
  void _applySpans(List<TextEditingController> list, List<double> values) {
    for (final c in list) {
      c.dispose();
    }
    list
      ..clear()
      ..addAll([for (final v in values) TextEditingController(text: _fmt(v))]);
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

  /// The model this tab is drawn from. The numbers on the tab are read from it
  /// and nowhere else, so a test can hold the screen to the same source.
  BuildingModel get model => _model;

  BuildingModel get _model {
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
    final applied = _appliedLayout;
    return BuildingModel(
      xSpans: xs.isEmpty ? const [5] : xs,
      ySpans: ys.isEmpty ? const [6] : ys,
      loads: AppState.instance.loads,
      floors: int.tryParse(_floors.text.trim()) ?? 1,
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
      // One plot per model: the polygon is the site's outline, not a second
      // field beside it. Without a site the model stands on the rectangle its
      // spans make, which is what it always did.
      site: applied == null ? null : SiteModel(outline: applied.boundary),
      explicitColumns: applied?.columns,
      // The columns the plan placed by hand. This model is rebuilt field by
      // field too, and a field left out is a column in the project that the tab
      // he draws on does not show.
      drawnColumns: appModel.drawnColumns,
      drawnBeams: appModel.drawnBeams,
      // The walls he drew on the sheet. The 3D draws a box per wall from this
      // list and from nothing else, so a model that leaves it out is a building
      // with no walls however many he drew. The drawing is read first and the
      // project's own wall rows are the fallback, for a project whose walls were
      // entered on the walls screen and never drawn.
      walls: _drawnWalls(appModel.walls),
      // The holes in the floor, drawn on the sheet beside the site's openings:
      // a plan that cuts a hole the 3D fills in is two buildings.
      openings: [..._appliedOpenings, ..._drawnHoles],
    );
  }

  /// The walls of the drawing, as the 3D wants them: a line, its thickness and
  /// the height it stands to.
  ///
  /// The drawing carries no height of its own. It takes the height of the row it
  /// already owns on the walls screen, so a wall he raised there is drawn at
  /// that height; a wall with no row yet takes the storey height, which is the
  /// height a wall drawn on this building stands to.
  List<WallNode>? _drawnWalls(List<WallNode>? fallback) {
    final storeyH = parseNumber(_storey.text) ?? 3.1;
    final held = <String, double>{
      for (final w in fallback ?? const <WallNode>[]) w.id: w.heightM,
    };
    final out = <WallNode>[
      for (final r in _drawn.walls)
        WallNode(
          id: r.id,
          x0: r.a.dx,
          y0: r.a.dy,
          x1: r.b.dx,
          y1: r.b.dy,
          thicknessM: r.thicknessM,
          heightM: (r.storeId != null ? held[r.storeId] : null) ?? storeyH,
        ),
    ];
    if (out.isNotEmpty) return out;
    return fallback;
  }

  /// The holes drawn on the sheet, as polygons on the plan.
  List<List<SitePoint>> get _drawnHoles => [
    for (final o in _drawn.openings)
      [
        SitePoint(o.a.dx, o.a.dy),
        SitePoint(o.b.dx, o.a.dy),
        SitePoint(o.b.dx, o.b.dy),
        SitePoint(o.a.dx, o.b.dy),
      ],
  ];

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
    // A field he emptied is taken out of the project, not written as the app's
    // default. The model still draws with a number - the tab has to draw
    // something - but the project keeps what he entered and only that. Writing
    // the fallback is what made an edit look reverted: clear the thickness,
    // leave the screen, come back, and the 140 the app opened on is there.
    final storey = parseNumber(_storey.text);
    final columnSide = parseNumber(_columnSide.text);
    final beamWidth = parseNumber(_beamWidth.text);
    final slabThickness = parseNumber(_slabThickness.text);
    AppState.instance.setGeometry(
      xSpans: m.xSpans,
      ySpans: m.ySpans,
      floors: m.floors,
      storeyHeightM: storey,
      storeyHeights: storey == null
          ? null
          : List<double>.filled(m.floors, storey),
      columnSideM: columnSide == null ? null : columnSide / 1000,
      beamWidthM: beamWidth == null ? null : beamWidth / 1000,
      slabThicknessM: slabThickness == null ? null : slabThickness / 1000,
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
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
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
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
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
      // The chip's ink, darkened until it clears the page it is drawn on: the
      // selection blue is the sheet's own colour and on the light theme it sat
      // at a fifth of the title's contrast, so "12 COLUMNS" was there and
      // unreadable. ModuleInk.on is the app's own answer to that, and it leaves
      // the dark sheet untouched.
      stateColor: ModuleInk.on(MColors.selection, context.palette),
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
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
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
              '${p.areaM2.toStringAsFixed(2)} m²  ·  '
              '${p.loadKN == null ? "no design load" : "${p.loadKN!.toStringAsFixed(1)} kN on the panel"}',
          value: p.loadKN == null ? '—' : p.loadKN!.toStringAsFixed(1),
          unit: unitOf('kN'),
        ),
      if (panels.length > 6)
        Text(
          'and ${panels.length - 6} more panels',
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
          ),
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
              'wL²/8 = ${line.beams.first.simpleMomentKNm == null ? "not read" : "${line.beams.first.simpleMomentKNm!.toStringAsFixed(1)} kN·m"}, a simple-span estimate only',
          value: line.lineLoadKNm == null
              ? '—'
              : line.lineLoadKNm!.toStringAsFixed(2),
          unit: unitOf('kN/m'),
          onTap: () => Navigator.of(
            context,
          ).push(appRoute<void>((_) => BeamLineScreen(line: line, model: m))),
        ),
    ];
  }

  /// The fire period the beams are judged against, set where the beams are
  /// read. The hours offered are the rows table 2-26 prints; the app has
  /// transcribed the two-hour row, so any other is a REVIEW rather than a pass.
  Widget _firePeriodRow() {
    final hours = AppState.instance.projectFireHours;
    final sheet = MTypeSheet.of(context);
    final value = hours == null
        ? tr('no fire period set')
        : '${hours.toStringAsFixed(hours == hours.roundToDouble() ? 0 : 1)} h';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FIRE PERIOD',
          style: sheet.meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            letterSpacing: track(1.2),
            fontWeight: FontWeight.w700,
          ),
        ),
        // The warning takes the whole line under the label. Beside it, it was
        // squeezed into the label's row and cut off at the right edge, which
        // leaves a sentence that stops mid-word.
        const SizedBox(height: 3),
        Text(
          value,
          style: sheet.item.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 11,
            // Not entered is not failed: a red "no fire period set" tells the
            // user a result went wrong when he has simply not answered yet.
            color: hours == null ? context.palette.muted : context.palette.ink,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final h in const [1.0, 1.5, 2.0, 3.0, 4.0])
              GestureDetector(
                onTap: () => _setFirePeriod(h),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.fill.withValues(
                      alpha: hours == h ? 0.16 : 0.05,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: context.palette.fill.withValues(
                        alpha: hours == h ? 0.45 : 0.15,
                      ),
                    ),
                  ),
                  child: Text(
                    '${h.toStringAsFixed(h == h.roundToDouble() ? 0 : 1)} h',
                    style: sheet.item.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 11,
                      fontWeight: hours == h
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// The spans the grid had before the drawing changed them, and what the
  /// drawing's columns said. Kept so "رجع بحوري" puts back what he had, and so
  /// the notice can name the grid it made.
  ({List<double> x, List<double> y})? _spansBeforeDrawing;
  String? _gridNotice;
  String? _gridRefusal;

  void _openDrawing() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlanEditorScreen(
          initial: _drawn,
          onChanged: (d) {
            setState(() => _drawn = d);
            // The grid follows the columns as they are drawn. A drawing that
            // places columns where the beams are not is a screen drawing one
            // building and designing another, and the difference does not show
            // until the sheets print.
            _followDrawing(d);
          },
        ),
      ),
    );
  }

  /// Reads the drawn columns as a grid, and moves the bays to it.
  ///
  /// Only when they are a grid: the same X lines crossed with the same Y lines,
  /// every intersection filled. Anything else is reported as what it is, with
  /// the column that is not on a line, and the bays stay where they were - a
  /// drawing is not rounded onto a grid it does not have.
  void _followDrawing(PlanDoc d) {
    if (d.columns.isEmpty) {
      setState(() {
        _gridNotice = null;
        _gridRefusal = null;
      });
      return;
    }
    final g = DrawnGrid.of(d);
    if (g == null || !g.isComplete) {
      setState(() {
        _gridNotice = null;
        _gridRefusal = _whyNotAGrid(d, g);
      });
      return;
    }
    final sameX = _sameSpans(g.xSpans, [
      for (final c in _x) parseNumber(c.text) ?? 0,
    ]);
    final sameY = _sameSpans(g.ySpans, [
      for (final c in _y) parseNumber(c.text) ?? 0,
    ]);
    if (sameX && sameY) {
      setState(() {
        _gridNotice = null;
        _gridRefusal = null;
      });
      return;
    }
    final before = (
      x: [for (final c in _x) parseNumber(c.text) ?? 0],
      y: [for (final c in _y) parseNumber(c.text) ?? 0],
    );
    final old = [..._x, ..._y];
    setState(() {
      _spansBeforeDrawing = before;
      _x
        ..clear()
        ..addAll([
          for (final v in g.xSpans) TextEditingController(text: _fmt(v)),
        ]);
      _y
        ..clear()
        ..addAll([
          for (final v in g.ySpans) TextEditingController(text: _fmt(v)),
        ]);
      _off.clear();
      _stair = null;
      _gridRefusal = null;
      _gridNotice =
          '${tr('The bays came from the drawn columns')}: '
          '${g.xSpans.length} × ${g.ySpans.length}, '
          '${g.widthM.toStringAsFixed(2)} × ${g.depthM.toStringAsFixed(2)} m';
    });
    _record();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in old) {
        c.dispose();
      }
    });
  }

  bool _sameSpans(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.005) return false;
    }
    return true;
  }

  /// What is wrong with the drawn columns, in the words of the drawing: the
  /// column that shares no line with any other, or the intersections that are
  /// missing.
  String? _whyNotAGrid(PlanDoc d, DrawnGrid? g) {
    if (d.columns.length < 2)
      return tr('Two columns at least are needed for a grid');
    for (final c in d.columns) {
      final sharesX = d.columns.any(
        (o) => o.id != c.id && (o.at.dx - c.at.dx).abs() <= 0.03,
      );
      final sharesY = d.columns.any(
        (o) => o.id != c.id && (o.at.dy - c.at.dy).abs() <= 0.03,
      );
      if (!sharesX && !sharesY) {
        return trf('{0} is not on a line with any other column', [c.id]);
      }
    }
    if (g != null && g.present < g.expected) {
      return trf('The grid has a hole: {0} of {1} crossings carry a column', [
        '${g.present}',
        '${g.expected}',
      ]);
    }
    return tr('The drawn columns are not a complete grid');
  }

  /// Puts the bays back the way they were before the drawing moved them.
  void _restoreSpans() {
    final before = _spansBeforeDrawing;
    if (before == null) return;
    final old = [..._x, ..._y];
    setState(() {
      _spansBeforeDrawing = null;
      _gridNotice = null;
      _x
        ..clear()
        ..addAll([
          for (final v in before.x) TextEditingController(text: _fmt(v)),
        ]);
      _y
        ..clear()
        ..addAll([
          for (final v in before.y) TextEditingController(text: _fmt(v)),
        ]);
      _off.clear();
    });
    _record();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in old) {
        c.dispose();
      }
    });
  }

  /// Put the drawn columns into the model, but only when they are a grid the
  /// engines can compute from: the same X lines crossed with the same Y lines,
  /// every intersection filled. A drawing that is not a grid is not rounded
  /// onto one here.
  void _useDrawnColumns() {
    final g = DrawnGrid.of(_drawn);
    if (g == null || !g.isComplete) return;
    final old = [..._x, ..._y];
    setState(() {
      _x
        ..clear()
        ..addAll([
          for (final v in g.xSpans) TextEditingController(text: _fmt(v)),
        ]);
      _y
        ..clear()
        ..addAll([
          for (final v in g.ySpans) TextEditingController(text: _fmt(v)),
        ]);
      _off.clear();
      _stair = null;
    });
    _record();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in old) {
        c.dispose();
      }
    });
  }

  /// The way into the drawing sheet, and what came back from it.
  List<Widget> _drawingEntry() {
    final b = _drawn.bounds;
    final g = DrawnGrid.of(_drawn);
    final complete = g != null && g.isComplete;
    final t = MTypeSheet.of(context);
    return [
      InkWell(
        onTap: _openDrawing,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 10, 11, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: context.palette.brand.withValues(alpha: 0.10),
            border: Border.all(
              color: context.palette.brand.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.architecture, size: 18, color: context.palette.brand),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('DRAW THE PLAN'),
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: track(1.4),
                        fontWeight: FontWeight.w800,
                        color: context.palette.brand,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tr('Two taps draw a wall.')} ${tr('One tap places a column.')}',
                      style: t.meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: context.palette.brand),
            ],
          ),
        ),
      ),
      if (!_drawn.isEmpty) ...[
        const SizedBox(height: 8),
        Text(
          '${_drawn.walls.length} ${tr('walls')} · ${_drawn.columns.length} ${tr('columns')}'
          '${b == null ? '' : '  ·  ${b.width.toStringAsFixed(2)} × ${b.height.toStringAsFixed(2)} m'}',
          style: t.meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            height: 1.4,
          ),
        ),
        if (_gridNotice != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.fromLTRB(11, 9, 9, 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _accent.withValues(alpha: 0.55)),
              color: _accent.withValues(alpha: 0.10),
            ),
            child: Row(
              children: [
                Icon(Icons.grid_on_outlined, size: 15, color: _accent),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _gridNotice!,
                    style: t.meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      height: 1.35,
                      color: _accent,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                TextButton(
                  onPressed: _restoreSpans,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    tr('Restore my grid'),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: _accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (complete && _gridNotice == null) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: _useDrawnColumns,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: MColors.selection.withValues(alpha: 0.45),
                ),
                color: MColors.selection.withValues(alpha: 0.07),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.grid_on_outlined,
                    size: 16,
                    color: MColors.selection,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      tr('USE THE DRAWN COLUMNS'),
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: track(1.1),
                        fontWeight: FontWeight.w800,
                        color: MColors.selection,
                      ),
                    ),
                  ),
                  Text(
                    '${g.present} / ${g.expected}',
                    style: t.meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      color: MColors.selection,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: MColors.selection,
                  ),
                ],
              ),
            ),
          ),
        ] else if (_gridRefusal != null || g != null)
          Text(
            _gridRefusal ?? tr('The drawn columns are not a complete grid'),
            style: t.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              height: 1.4,
              color: MColors.review,
            ),
          ),
      ],
    ];
  }

  void _setFirePeriod(double hours) {
    AppState.instance.touch('cover', 'fireHours', hours);
    setState(() {});
  }

  List<Widget> _plan(BuildingModel m, List<ColumnNode> cols) {
    final live = m.columns
        .where((c) => !_off.contains('${c.i},${c.j}'))
        .toList();
    final removed = m.columns.length - live.length;
    return [
      // The fire period is the first input the beams sheet reads: it decides
      // whether a beam's cover was checked against a table at all. A project
      // that set none is INPUT BLOCKED on every line, so the input sits at the
      // top of the project's own sheet, not buried on Inputs.
      _firePeriodRow(),
      const SizedBox(height: 14),
      // The empty-model path: a plot in, a suggested column grid out. It is
      // here and not on a screen of its own, because the grid it hands back is
      // this model's grid and this is the model.
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _suggestGrid,
          child: Text(
            tr('Suggest a grid from the plot'),
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 11,
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      // The drawing first: it is the thing the reader came to see, and the
      // thing the sections below it describe. It used to sit last, behind two
      // and a half screens of scroll, under a tab called PLAN.
      SectionLabel('PLAN, DRAWN', trailing: tr('from the project')),
      // The surface is the project's own footprint, not a 20 by 15 sheet: the
      // plan he draws on is the plan he has, so the drawing fills the surface
      // instead of sitting in the bottom half of an empty one.
      ..._drawingEntry(),
      const SizedBox(height: 12),
      PlanDrawSection(
        metresAcross: m.widthM,
        metresDeep: m.depthM,
        // The grid's own columns, drawn where they stand. The section used to
        // mark only the columns he placed by hand, so a model with twelve
        // columns from the grid drew an empty plan under a line that counted
        // them.
        gridColumns: [
          for (final c in cols)
            PlanColumnMark(at: Offset(c.xM, c.yM), id: c.id),
        ],
      ),
      const SizedBox(height: 18),
      // The grid is the only place the size is set. The rectangle is what
      // the grid adds up to, printed as a value rather than offered as a
      // second field: two writable controls for one dimension is how a
      // building comes out as one he did not draw.
      SectionLabel(
        m.site == null ? 'THE RECTANGLE' : 'THE PLOT',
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
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 10.5,
        ),
      ),
      const SizedBox(height: 12),
      if (m.site != null)
        SizedBox(height: 300, child: PolygonPlan(model: m))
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
              stair: _stair == null
                  ? const <double>[]
                  : <double>[_stair!.$1.toDouble(), _stair!.$2.toDouble()],
            );
          }),
        ),
      const SizedBox(height: 8),
      Row(
        children: [
          OutlinedButton(
            onPressed: () => setState(() => _markingStair = !_markingStair),
            style: OutlinedButton.styleFrom(
              // A blue-grey pair written into the screen: the second source of
              // colour again, this time as literals. The button is the accent
              // when it is armed and the muted ink when it is not.
              foregroundColor: _markingStair
                  ? MColors.selection
                  : MColors.mutedSheet,
              side: BorderSide(
                color: _markingStair ? MColors.selection : MColors.borderDeep,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 30),
            ),
            child: Text(
              _markingStair
                  ? tr('TAP A BAY FOR THE STAIR')
                  : tr('MARK THE STAIR'),
              style: TextStyle(fontSize: 9.5, letterSpacing: track(1.2)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(
                'Tap an intersection to take a column off, tap it again to put it back.',
              ),
              style: MTypeSheet.of(context).meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
              ),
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
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            height: 1.45,
            color: context.palette.fail,
          ),
        ),
      ],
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
          style: TextStyle(fontSize: 11, color: context.palette.fail),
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
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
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
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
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
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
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
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 14,
              ),
              decoration: _fieldDecoration(context.palette),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            tr('m'),
            style: MTypeSheet.of(context).unit.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
            ),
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
        'design load ${m.designLoadKnm2 == null ? "not entered" : "${m.designLoadKnm2!.toStringAsFixed(3)} kN/m²"}',
        style: MTypeSheet.of(context).meta.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
        ),
      ),
      const SizedBox(height: 20),
      SectionLabel('WHAT EACH COLUMN CARRIES', trailing: 'OWN ENGINE'),
      const SizedBox(height: 4),
      for (final c in cols)
        _ColumnRow(
          c: c,
          perFloor: m.loadPerFloorOn(c) ?? 0,
          base: m.loadAtBaseOn(c) ?? 0,
          floors: m.floors,
        ),
      const SizedBox(height: 8),
      Text(
        tributarySentence(m, cols),
        style: MTypeSheet.of(context).meta.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
        ),
      ),
      const SizedBox(height: 18),
    ];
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
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                value,
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 15,
                ),
              ),
              SizedBox(
                width: 44,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    unit,
                    style: MTypeSheet.of(context).unit.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
            ),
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
    return Row(
      children: [
        SizedBox(
          width: 66,
          child: Text(
            label,
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 11,
            ),
          ),
        ),
        // The fields share what the label leaves, instead of holding a fixed
        // width: a grid of four bays in one direction is four fields, and a
        // fixed 62 px each ran off the screen.
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < controllers.length; i++) ...[
                Expanded(
                  child: TextField(
                    controller: controllers[i],
                    onChanged: (_) => onChanged(),
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: MTypeSheet.of(context).value.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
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
            ],
          ),
        ),
        IconButton(
          onPressed: onAdd,
          icon: Icon(Icons.add, size: 16, color: context.palette.muted),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
        ),
      ],
    );
  }
}

class _ColumnRow extends StatelessWidget {
  const _ColumnRow({
    required this.c,
    required this.perFloor,
    required this.base,
    required this.floors,
  });
  final ColumnNode c;
  final double perFloor;
  final double base;
  final int floors;

  @override
  Widget build(BuildContext context) {
    final his = BuildingModel.scheduleAreaM2[c.id];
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
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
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
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                base.toStringAsFixed(1),
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 16,
                ),
              ),
              SizedBox(
                width: 40,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    tr(unitOf('kN')),
                    style: MTypeSheet.of(context).unit.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '$floors floors × ${perFloor.toStringAsFixed(1)} kN, so ${base.toStringAsFixed(1)} kN at the base',
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              color: const Color(0xFF8CA0B8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            his == null
                ? 'his schedule names no ${c.id}'
                : differs
                ? 'his schedule says ${his.toStringAsFixed(2)} m² for ${c.id}'
                : 'his schedule says the same: ${his.toStringAsFixed(2)} m²',
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              color: differs
                  ? context.palette.review
                  : context.palette.mutedDeep,
            ),
          ),
        ],
      ),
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
    // The grid is the page's own ink, not the accent: a drawing's grid is grey
    // on black, and a blue grid on a black page reads as a highlight that means
    // something. The accent is for what is chosen.
    grid: p.ink.withValues(
      alpha: p.brightness == Brightness.light ? 0.45 : 0.28,
    ),
    // A tint of the same ink, not a surface colour: the panels are the page
    // with a little ink in it, never a filled block.
    panel: p.ink.withValues(
      alpha: p.brightness == Brightness.light ? 0.04 : 0.05,
    ),
    node: p.ink,
    ring: p.ground,
  );
}

/// What the column rows add up to, said in numbers rather than left to be
/// subtracted by eye. The areas are the model's own, and the difference from the
/// plan is arithmetic on them: a sum that comes out over the plan is ground
/// claimed twice, and one that comes out under it is ground no column carries.
String tributarySentence(BuildingModel m, List<ColumnNode> cols) {
  final sum = cols.fold(0.0, (a, c) => a + c.tributaryM2);
  final plan = m.planAreaM2;
  final diff = sum - plan;
  final head =
      'Tributary areas sum to ${sum.toStringAsFixed(2)} m² against a plan of ${plan.toStringAsFixed(2)} m²';
  if (diff.abs() <= 0.005) {
    return '$head: every square metre of the plan belongs to one column.';
  }
  if (diff > 0) {
    return '$head: ${diff.toStringAsFixed(2)} m² is counted twice.';
  }
  return '$head: ${(-diff).toStringAsFixed(2)} m² belongs to no column.';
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
