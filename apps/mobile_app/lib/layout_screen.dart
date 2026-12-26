// Site layout: the plot in, a suggested column grid out.
//
// The empty-model path: the engineer has a plot and nothing drawn on it. He
// enters the boundary, the floors, the live load and the slab thickness he has
// chosen; this screen proposes where the columns go, how many, and which way the
// grid runs, and says why for each of those three.
//
// It is a suggestion and it says so on the screen. Nothing is written into the
// model until he takes it, and a grid that the Model screen cannot hold (turned
// off the axes, or not a rectangle) is not offered to it at all rather than
// straightened into one.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/site_geometry.dart';
import 'design/site_plan.dart';
import 'design/tokens.dart';
import 'layout_engine.dart';
import 'l10n.dart';

class LayoutScreen extends StatefulWidget {
  const LayoutScreen({super.key});

  @override
  State<LayoutScreen> createState() => _LayoutScreenState();
}

class _LayoutScreenState extends State<LayoutScreen> {
  int _tab = 0;
  String _shape = 'rect';
  String? _selected;

  /// What he changed by hand after the engine ran: columns he took off, and
  /// columns he put down himself. They are kept in the project, so the screen
  /// opens on the grid he left rather than on a fresh suggestion.
  final Set<String> _removed = <String>{};
  final List<SitePoint> _added = <SitePoint>[];
  bool _addMode = false;
  String? _placementNote;

  final _w = TextEditingController(text: '20');
  final _d = TextEditingController(text: '15');
  final _notchW = TextEditingController(text: '6');
  final _notchD = TextEditingController(text: '5');
  final _base = TextEditingController(text: '24');
  final _height = TextEditingController(text: '14');
  final _apex = TextEditingController(text: '10');
  final _custom = TextEditingController(
    text: '0,0; 20,0; 20,15; 6,15; 6,20; 0,20',
  );

  // His own numbers, where the project already has them. A value the project
  // does not hold stays blank rather than becoming a plausible default.
  late final _floors = TextEditingController(
    text: AppState.instance.text('layout', 'floors', ''),
  );
  late final _live = TextEditingController(
    text: AppState.instance.text(
      'layout',
      'live',
      AppState.instance.text('loads', 'live', ''),
    ),
  );
  late final _thickness = TextEditingController(
    text: AppState.instance.text(
      'layout',
      'thickness',
      // The slab's thickness is the model's one number: the slab screen used
      // to write a key of its own, and this fallback read it. It reads the
      // model's now, so a layout drawn after he types a thickness draws it.
      AppState.instance.slabThicknessTextMm ?? '',
    ),
  );
  late final _fy = TextEditingController(
    text: AppState.instance.text(
      'layout',
      'fy',
      AppState.instance.text('slab', 'fy', ''),
    ),
  );
  late final _minBay = TextEditingController(
    text: AppState.instance.text('layout', 'minBay', ''),
  );
  late final _slope = TextEditingController(
    text: AppState.instance.text('layout', 'slope', ''),
  );
  late final _slopeDir = TextEditingController(
    text: AppState.instance.text('layout', 'slopeDir', '0'),
  );
  // An opening in the slab: a light well or a shaft, entered as a rectangle.
  late final _opX = TextEditingController(
    text: AppState.instance.text('layout', 'opX', ''),
  );
  late final _opY = TextEditingController(
    text: AppState.instance.text('layout', 'opY', ''),
  );
  late final _opW = TextEditingController(
    text: AppState.instance.text('layout', 'opW', ''),
  );
  late final _opD = TextEditingController(
    text: AppState.instance.text('layout', 'opD', ''),
  );

  /// The plot the project already holds, as "x,y;x,y;...", when a grid has been
  /// taken. Empty when the project has never had one.
  static String _storedPlot() =>
      AppState.instance.text('layout', 'appliedBoundary', '');

  /// The openings the project already holds, as polygons of x,y chunks.
  static List<List<SitePoint>> _storedOpenings() {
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

  @override
  void initState() {
    super.initState();
    // The screen opens on the plot the project holds. A plot that has been taken
    // once is the one he is editing now; opening on a default rectangle would
    // hide the plot he already has and invite a second one.
    final stored = _storedPlot();
    if (stored.isNotEmpty) {
      final pts = <SitePoint>[];
      for (final chunk in stored.split(';')) {
        final f = chunk.split(',');
        if (f.length != 2) continue;
        final x = double.tryParse(f[0]), y = double.tryParse(f[1]);
        if (x == null || y == null) continue;
        pts.add(SitePoint(x, y));
      }
      if (pts.length >= 3) {
        _shape = 'corners';
        _custom.text = stored;
        // A rectangle still shows its two sides, so the common case stays typed
        // in the two fields rather than in six coordinates.
        final rect =
            pts.length == 4 &&
            pts[0].y == pts[1].y &&
            pts[1].x == pts[2].x &&
            pts[2].y == pts[3].y &&
            pts[3].x == pts[0].x;
        if (rect) {
          _shape = 'rect';
          _w.text = (pts[1].x - pts[0].x).abs().toStringAsFixed(2);
          _d.text = (pts[2].y - pts[1].y).abs().toStringAsFixed(2);
        }
      }
    }
    final storedOpenings = _storedOpenings();
    if (storedOpenings.length == 1) {
      final o = storedOpenings.first;
      final xs = o.map((p) => p.x).toList()..sort();
      final ys = o.map((p) => p.y).toList()..sort();
      _opX.text = xs.first.toStringAsFixed(2);
      _opY.text = ys.first.toStringAsFixed(2);
      _opW.text = (xs.last - xs.first).toStringAsFixed(2);
      _opD.text = (ys.last - ys.first).toStringAsFixed(2);
    }
    final removed = AppState.instance.text('layout', 'manualRemoved', '');
    for (final id in removed.split(',')) {
      if (id.trim().isNotEmpty) _removed.add(id.trim());
    }
    final added = AppState.instance.text('layout', 'manualAdded', '');
    for (final chunk in added.split(';')) {
      final f = chunk.split(',');
      if (f.length != 2) continue;
      final x = double.tryParse(f[0]), y = double.tryParse(f[1]);
      if (x == null || y == null) continue;
      _added.add(SitePoint(x, y));
    }
  }

  void _saveEdits() {
    AppState.instance.touch('layout', 'manualRemoved', _removed.join(','));
    AppState.instance.touch(
      'layout',
      'manualAdded',
      [
        for (final p in _added)
          '${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)}',
      ].join(';'),
    );
    setState(() {});
  }

  /// The engine's columns, minus his deletions, plus his own - with the areas
  /// recomputed, because a column taken off hands its area to its neighbours and
  /// one put down takes a share of theirs.
  List<LayoutColumn> _columnsOf(LayoutSuggestion s) {
    final kept = s.columns.where((c) => !_removed.contains(c.id)).toList();
    final points = [for (final c in kept) c.at, ..._added];
    final areas = tributaryAreas(
      boundary: s.boundary,
      points: points,
      openings: s.input.openings,
    );
    final out = <LayoutColumn>[];
    for (var i = 0; i < points.length; i++) {
      final isAdded = i >= kept.length;
      final base = isAdded ? null : kept[i];
      out.add(
        LayoutColumn(
          id: base?.id ?? 'M${i - kept.length + 1}',
          at: points[i],
          kind: base?.kind ?? 'edge',
          tributaryM2: areas[i],
          liveLoadKN:
              areas[i] * (s.input.floors ?? 0) * (s.input.liveLoadKnm2 ?? 0),
          levelOffsetM: base?.levelOffsetM ?? 0,
          edgeDistanceM: base?.edgeDistanceM ?? 0,
        ),
      );
    }
    return out;
  }

  void _placeColumn(LayoutSuggestion s, SitePoint at) {
    final cols = _columnsOf(s);
    final problem = columnPlacementProblem(
      at: at,
      boundary: s.boundary,
      existing: [for (final c in cols) c.at],
      openings: s.input.openings,
      spacingM: s.minSpacingM,
    );
    if (problem != null) {
      setState(() => _placementNote = problem);
      return;
    }
    setState(() {
      _added.add(at);
      _placementNote = null;
    });
    _saveEdits();
  }

  @override
  void deactivate() {
    AppState.instance.flush();
    super.deactivate();
  }

  @override
  void dispose() {
    for (final c in [
      _w,
      _d,
      _notchW,
      _notchD,
      _base,
      _height,
      _apex,
      _custom,
      _floors,
      _live,
      _thickness,
      _fy,
      _minBay,
      _slope,
      _slopeDir,
      _opX,
      _opY,
      _opW,
      _opD,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _touch(String key, String v) {
    final parsed = double.tryParse(v.trim());
    AppState.instance.touch('layout', key, parsed);
    setState(() {});
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  /// The plot as the shape fields describe it, or null when they do not
  /// describe one.
  List<SitePoint>? _boundary() {
    switch (_shape) {
      case 'rect':
        final w = _v(_w), d = _v(_d);
        if (w <= 0 || d <= 0) return null;
        return rectangleBoundary(w, d);
      case 'L':
        final w = _v(_w), d = _v(_d), nw = _v(_notchW), nd = _v(_notchD);
        if (w <= 0 || d <= 0 || nw <= 0 || nd <= 0 || nw >= w || nd >= d)
          return null;
        return lBoundary(w, d, nw, nd);
      case 'tri':
        final b = _v(_base), h = _v(_height), a = _v(_apex);
        if (b <= 0 || h <= 0 || a < 0 || a > b) return null;
        return triangleBoundary(b, h, a);
      case 'custom':
        final pts = <SitePoint>[];
        for (final chunk in _custom.text.split(';')) {
          final parts = chunk.split(',');
          if (parts.length != 2) continue;
          final x = double.tryParse(parts[0].trim());
          final y = double.tryParse(parts[1].trim());
          if (x == null || y == null) continue;
          pts.add(SitePoint(x, y));
        }
        if (pts.length < 3) return null;
        return pts;
    }
    return null;
  }

  /// The widest column the project has designed, m, or the fallback 0.50 when it
  /// has none. The spacing limit is built from it, so a project with 300 mm
  /// columns is not held to a 500 mm column's limit.
  double get _projectColumnSideM {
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
    return side > 0 ? side / 1000 : kDefaultColumnSideM;
  }

  /// The opening, when the four numbers make a rectangle.
  List<List<SitePoint>> get _openings {
    final x = double.tryParse(_opX.text.trim());
    final y = double.tryParse(_opY.text.trim());
    final w = double.tryParse(_opW.text.trim());
    final d = double.tryParse(_opD.text.trim());
    if (x == null || y == null || w == null || d == null || w <= 0 || d <= 0)
      return const [];
    return [
      [
        SitePoint(x, y),
        SitePoint(x + w, y),
        SitePoint(x + w, y + d),
        SitePoint(x, y + d),
      ],
    ];
  }

  /// The plot the grid is generated in: the buildable area when the project's
  /// site carries setbacks, the plot itself when it does not. A setback that
  /// only trimmed the drawing would leave the bays sized for land he cannot
  /// build on.
  List<SitePoint>? _buildableOf(List<SitePoint> plot) {
    final site = AppState.instance.model.site;
    if (site == null || site.setbacks.isEmpty) return plot;
    final g = SiteGeometry.of(
      SiteModel(
        outline: site.outline,
        setbacks: site.setbacks,
        datumKind: site.datumKind,
        datumValue: site.datumValue,
        datumName: site.datumName,
      ),
    );
    final b = g?.buildable;
    return (b != null && b.length >= 3) ? b : plot;
  }

  SiteInput? get _input {
    final plot = _boundary();
    if (plot == null) return null;
    final b = _buildableOf(plot)!;
    final slopeText = _slope.text.trim();
    return SiteInput(
      boundary: b,
      floors: int.tryParse(_floors.text.trim()),
      liveLoadKnm2: double.tryParse(_live.text.trim()),
      slabThicknessMm: double.tryParse(_thickness.text.trim()),
      fyMpa: double.tryParse(_fy.text.trim()),
      fcuMpa: double.tryParse(AppState.instance.text('slab', 'fcu', '30')),
      minBayM: double.tryParse(_minBay.text.trim()),
      columnSideM: _projectColumnSideM,
      openings: _openings,
      slopePercent: slopeText.isEmpty ? null : double.tryParse(slopeText),
      slopeDirectionDeg: slopeText.isEmpty
          ? null
          : double.tryParse(_slopeDir.text.trim()),
    );
  }

  LayoutSuggestion? get _suggestion {
    final i = _input;
    if (i == null || !i.isComplete) return null;
    try {
      return suggestColumnLayout(i);
    } on StateError {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _suggestion;
    final problems =
        _input?.problems() ??
        <String>[tr('The plot is not a closed shape yet.')];
    final stateWord = s == null
        ? tr('INPUTS')
        : (s.hasSevereWarning ? tr('REVIEW') : tr('SUGGESTION'));
    final stateColor = s == null
        ? context.palette.muted
        : (s.hasSevereWarning ? MColors.review : context.palette.inkSoft);
    return SheetScaffold(
      title: tr('Site layout'),
      subtitle: 'COLUMN GRID FROM THE PLOT',
      stateWord: stateWord,
      stateColor: stateColor,
      tabs: [tr('PLAN'), tr('COLUMNS'), tr('WHY')],
      // The plan tab is long and it is read scrolled: a row cut in half by the
      // tab strip reads as a fault, so the top of the list fades into the page.
      fadeTop: true,
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0
          ? _plan(s, problems)
          : _tab == 1
          ? _columns(s)
          : _why(s),
    );
  }

  // ------------------------------------------------------------------ plan --

  List<Widget> _plan(LayoutSuggestion? s, List<String> problems) {
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: context.palette.inkSoft.withValues(alpha: 0.08),
          border: Border.all(
            color: context.palette.inkSoft.withValues(alpha: 0.30),
          ),
        ),
        child: Text(
          tr(
            'A suggestion, not a design. Nothing here is written into the model: this is a proposed grid for you '
            'to take, change or throw away.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10.5,
            height: lineHeight(1.45),
            color: context.palette.inkSoft,
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
      ),
      const SizedBox(height: 16),
      SectionLabel(
        tr('THE PLOT'),
        trailing: s == null ? null : '${s.areaM2.toStringAsFixed(1)} m²',
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          _chip('rect', tr('Rectangle')),
          const SizedBox(width: 6),
          _chip('L', tr('L shape')),
          const SizedBox(width: 6),
          _chip('tri', tr('Triangle')),
          const SizedBox(width: 6),
          _chip('custom', tr('Corners')),
        ],
      ),
      const SizedBox(height: 12),
      ..._shapeFields(),
      const SizedBox(height: 6),
      SectionLabel(tr('THE INPUTS'), trailing: tr('saved with the project')),
      const SizedBox(height: 8),
      SheetField(
        label: tr('Floors'),
        unit: '',
        controller: _floors,
        onChanged: (v) => _touch('floors', v),
      ),
      SheetField(
        label: tr('Live load'),
        unit: unitOf('kN/m²'),
        source: tr('the loads screen holds the project value'),
        controller: _live,
        onChanged: (v) => _touch('live', v),
      ),
      SheetField(
        label: tr('Slab thickness'),
        unit: 'mm',
        source: tr('what the bay is measured against'),
        controller: _thickness,
        onChanged: (v) => _touch('thickness', v),
      ),
      SheetField(
        label: tr('Steel grade  fy'),
        unit: 'MPa',
        controller: _fy,
        onChanged: (v) => _touch('fy', v),
      ),
      SheetField(
        label: tr('Smallest bay, if you want one'),
        unit: 'm',
        source: tr('left blank: no lower limit is applied'),
        controller: _minBay,
        onChanged: (v) => _touch('minBay', v),
      ),
      SheetField(
        label: tr('Ground slope'),
        unit: '%',
        source: tr('blank: the plot is taken as level'),
        controller: _slope,
        onChanged: (v) => _touch('slope', v),
      ),
      SheetField(
        label: tr('The ground falls towards'),
        unit: '°',
        source: tr('0 is +x, 90 is +y; used only when a slope is entered'),
        controller: _slopeDir,
        onChanged: (v) => _touch('slopeDir', v),
      ),
      SectionLabel(tr('AN OPENING, IF THERE IS ONE'), trailing: tr('optional')),
      const SizedBox(height: 8),
      SheetField(
        label: tr('Opening from x'),
        unit: 'm',
        controller: _opX,
        onChanged: (v) => _touch('opX', v),
      ),
      SheetField(
        label: tr('Opening from y'),
        unit: 'm',
        controller: _opY,
        onChanged: (v) => _touch('opY', v),
      ),
      SheetField(
        label: tr('Opening width'),
        unit: 'm',
        controller: _opW,
        onChanged: (v) => _touch('opW', v),
      ),
      SheetField(
        label: tr('Opening depth'),
        unit: 'm',
        controller: _opD,
        onChanged: (v) => _touch('opD', v),
      ),
      const SizedBox(height: 8),
      if (s == null)
        _problems(problems)
      else ...[
        SectionLabel(tr('THE GRID'), trailing: tr('OWN ENGINE')),
        const SizedBox(height: 10),
        _summary(s),
        const SizedBox(height: 12),
        Container(
          height: 330,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: context.palette.fill.withValues(alpha: 0.03),
            border: Border.all(
              color: context.palette.fill.withValues(alpha: 0.10),
            ),
          ),
          padding: const EdgeInsets.all(10),
          child: SitePlanDrawing(
            suggestion: s,
            selected: _selected,
            columns: _columnsOf(s),
            onSelect: (id) => setState(() {
              _selected = id;
              _placementNote = null;
            }),
            onTapPoint: _addMode ? (at) => _placeColumn(s, at) : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          trf(
            '{0} columns on {1} bays by {2} bays. Bays {3} m by {4} m, centre to centre. Tap a column for what it carries. The effective span is shorter by half a beam at each end, and this project has no beam widths yet, so the slab is held to the larger of the two spans.',
            [
              '${s.columnCount}',
              '${s.baysU.length}',
              '${s.baysV.length}',
              s.baysU.isEmpty ? '-' : s.baysU.first.toStringAsFixed(2),
              s.baysV.isEmpty ? '-' : s.baysV.first.toStringAsFixed(2),
            ],
          ),
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'Closest two columns: {0} m apart ({1}). Smallest allowed: {2} m - a {3} m column, its footing projection '
            'on both sides, and the clear space two footings need (office rule, computed in minColumnSpacingM). '
            'Anything closer is merged into one column.',
            [
              s.closestPairM.toStringAsFixed(2),
              s.closestPair,
              s.minSpacingM.toStringAsFixed(2),
              s.columnSideM.toStringAsFixed(2),
            ],
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11,
            height: lineHeight(1.45),
            color: context.palette.mutedDeep,
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(
              onPressed: () => setState(() {
                _addMode = !_addMode;
                _placementNote = null;
              }),
              style: OutlinedButton.styleFrom(
                foregroundColor: _addMode
                    ? MColors.selection
                    : context.palette.inkSoft,
                side: BorderSide(
                  color: _addMode
                      ? MColors.selection
                      : context.palette.fill.withValues(alpha: 0.25),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 30),
              ),
              child: Text(
                _addMode
                    ? tr('TAP THE PLOT TO PLACE A COLUMN')
                    : tr('ADD A COLUMN BY HAND'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: track(1.0),
                  fontWeight: FontWeight.w700,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                _placementNote != null
                    ? trf('Not placed: {0}.', [_placementNote!])
                    : trf('{0} taken off, {1} added by hand.', [
                        '${_removed.length}',
                        '${_added.length}',
                      ]),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 9,
                  height: lineHeight(1.35),
                  color: _placementNote != null
                      ? context.palette.fail
                      : context.palette.mutedDeep,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          ],
        ),
        if (_selected != null) ...[
          const SizedBox(height: 10),
          _selectedColumn(s),
        ],
        if (s.combinedFootingPairs.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionLabel(
            tr('COMBINED FOOTING PAIRS'),
            trailing: '${s.combinedFootingPairs.length}',
          ),
          const SizedBox(height: 8),
          Text(
            trf(
              'A second limit, for a different reason: under {0} m the two footings touch, because each is at least '
              '{1} m wide ({2} m column + 2 x {3} m projection) before it carries any load, and once each is sized for '
              'its own column there is no soil left between them. The {4} m limit above is about the columns merging; '
              'this one is about the footings touching.',
              [
                kCombinedFootingSpacingM.toStringAsFixed(2),
                (s.columnSideM + 2 * kFootingProjectionM).toStringAsFixed(2),
                s.columnSideM.toStringAsFixed(2),
                kFootingProjectionM.toStringAsFixed(2),
                s.minSpacingM.toStringAsFixed(2),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.45),
              color: context.palette.mutedDeep,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
          const SizedBox(height: 6),
          for (final p in s.combinedFootingPairs)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                trf('{0} + {1} · {2} m apart', [
                  p.a,
                  p.b,
                  p.distanceM.toStringAsFixed(2),
                ]),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  color: MColors.review,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                // The hand-off: the pair list is written into the project so the
                // footings module can read it instead of designing two footings
                // that overlap.
                AppState.instance.touch(
                  'layout',
                  'combinedPairs',
                  [
                    for (final p in s.combinedFootingPairs)
                      '${p.a}+${p.b}:${p.distanceM.toStringAsFixed(2)}',
                  ].join(';'),
                );
                // The number is stored with the reason it has, so the module that
                // reads it does not have to guess where 2.00 came from.
                AppState.instance.touch(
                  'layout',
                  'combinedPairsSpacing',
                  kCombinedFootingSpacingM,
                );
                AppState.instance.touch(
                  'layout',
                  'combinedPairsSpacingWhy',
                  '${kCombinedFootingSpacingM.toStringAsFixed(2)} m: a footing is at least '
                      '${(s.columnSideM + 2 * kFootingProjectionM).toStringAsFixed(2)} m wide '
                      '(${s.columnSideM.toStringAsFixed(2)} column + 2 x ${kFootingProjectionM.toStringAsFixed(2)} '
                      'projection), so under this the two footings touch once each is sized for its own column. '
                      'Not the same limit as the ${s.minSpacingM.toStringAsFixed(2)} m one, which merges columns.',
                );
                setState(() {});
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: MColors.review,
                side: BorderSide(color: MColors.review.withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(
                tr('Send these pairs to the footings module'),
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          ),
          SizedBox(height: 4),
          Text(
            tr(
              'Written to the project as layout.combinedPairs. The footings module does not read it yet: that wiring '
              'is the next step, and until it is done this list is what it has to be given.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9,
              height: lineHeight(1.4),
              color: context.palette.mutedDeep,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
        ],
        if (s.warnings.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionLabel(
            tr('WHAT DOES NOT HOLD'),
            trailing: '${s.warnings.length}',
          ),
          const SizedBox(height: 8),
          for (final w in s.warnings) _warning(w),
        ],
        const SizedBox(height: 16),
        _takeIt(s),
      ],
    ];
  }

  List<Widget> _shapeFields() {
    switch (_shape) {
      case 'rect':
        return [
          SheetField(
            label: tr('Width'),
            unit: 'm',
            controller: _w,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Depth'),
            unit: 'm',
            controller: _d,
            onChanged: (_) => setState(() {}),
          ),
        ];
      case 'L':
        return [
          SheetField(
            label: tr('Width'),
            unit: 'm',
            controller: _w,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Depth'),
            unit: 'm',
            controller: _d,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Notch width'),
            unit: 'm',
            controller: _notchW,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Notch depth'),
            unit: 'm',
            controller: _notchD,
            onChanged: (_) => setState(() {}),
          ),
        ];
      case 'tri':
        return [
          SheetField(
            label: tr('Base'),
            unit: 'm',
            controller: _base,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Height'),
            unit: 'm',
            controller: _height,
            onChanged: (_) => setState(() {}),
          ),
          SheetField(
            label: tr('Apex from the left end'),
            unit: 'm',
            controller: _apex,
            onChanged: (_) => setState(() {}),
          ),
        ];
      default:
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: _custom,
              minLines: 2,
              maxLines: 4,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 12,
                height: lineHeight(1.4),
                color: context.palette.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                labelText: tr(
                  'Corners, x,y; x,y; ... in metres, in order round the plot',
                ),
                labelStyle: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10,
                  color: context.palette.muted,
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ];
    }
  }

  Widget _chip(String key, String label) {
    final on = _shape == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _shape = key;
          _selected = null;
        }),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: on
                ? MColors.selection.withValues(alpha: 0.16)
                : context.palette.fill.withValues(alpha: 0.04),
            border: Border.all(
              color: on
                  ? MColors.selection.withValues(alpha: 0.75)
                  : context.palette.fill.withValues(alpha: 0.10),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              color: on ? context.palette.ink : context.palette.inkSoft,
            ),
          ),
        ),
      ),
    );
  }

  Widget _problems(List<String> problems) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: MColors.reviewSoft.withValues(alpha: 0.10),
        border: Border.all(color: MColors.review.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('No grid is suggested until these are in:'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
          SizedBox(height: 6),
          for (final p in problems)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '· ${tr(p)}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  height: lineHeight(1.4),
                  color: context.palette.inkSoft,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
        ],
      ),
    );
  }

  Widget _summary(LayoutSuggestion s) {
    // Every tile carries where its number came from, in the same 8 pt line the
    // rest of the app uses for a cell reference.
    return Row(
      children: [
        _metric(tr('Columns'), '${_columnsOf(s).length}', tr('on the plan')),
        const SizedBox(width: 8),
        _metric(
          tr('Bays'),
          '${s.baysU.length} × ${s.baysV.length}',
          tr('computed'),
        ),
        const SizedBox(width: 8),
        _metric(
          tr('Bay limit'),
          '${s.maxShortSpanM.toStringAsFixed(2)} m',
          tr('slab engine'),
        ),
        const SizedBox(width: 8),
        // The floor under the thickness: 80 mm for a slab cast in place under
        // static loads, 120 mm under dynamic or moving loads, which the code does
        // not define and he switches on himself (cl. 6-2-1-2-1 item 3, p. 6-4).
        _metric(
          tr('Slab min'),
          '${s.worstThicknessRequiredMm.toStringAsFixed(0)} mm',
          '${tr('slab engine')} · ${tr('cl 6-2-1-2-1 item 3 (p.6-4)')} · ${tr('static loads')}',
        ),
      ],
    );
  }

  Widget _condition(String label, String value, String note) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                value,
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            note,
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, String source) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: context.palette.fill.withValues(alpha: 0.045),
          border: Border.all(
            color: context.palette.fill.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MTypeSheet.of(context).meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(height: 2),
            Text(
              source,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 7.5,
                letterSpacing: track(0.3),
                color: context.palette.mutedDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectedColumn(LayoutSuggestion s) {
    final cols = _columnsOf(s);
    if (cols.isEmpty) {
      // Same rule: the slot keeps its line and names what is missing.
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          tr(
            'No column of this suggestion can be shown yet: the model carries '
            'no column at that position',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            color: context.palette.muted,
          ),
        ),
      );
    }
    final c = cols.firstWhere(
      (c) => c.id == _selected,
      orElse: () => cols.first,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.palette.inkSoft.withValues(alpha: 0.06),
        border: Border.all(
          color: context.palette.inkSoft.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trf('{0} · {1}', [c.id, tr(c.kind)]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
          const SizedBox(height: 5),
          Text(
            trf(
              'at {0}, {1} m  ·  carries {2} m²  ·  live load {3} kN over {4} floors  ·  base {5} m below the highest '
              'ground point',
              [
                c.at.x.toStringAsFixed(2),
                c.at.y.toStringAsFixed(2),
                c.tributaryM2.toStringAsFixed(2),
                c.liveLoadKN.toStringAsFixed(1),
                '${s.input.floors}',
                c.levelOffsetM.abs().toStringAsFixed(2),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.45),
              color: context.palette.inkSoft,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    if (c.id.startsWith('M')) {
                      final index = int.tryParse(c.id.substring(1));
                      if (index != null && index - 1 < _added.length)
                        _added.removeAt(index - 1);
                    } else {
                      _removed.add(c.id);
                    }
                    _selected = null;
                  });
                  _saveEdits();
                },
                style: TextButton.styleFrom(
                  foregroundColor: context.palette.fail,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 26),
                ),
                child: Text(
                  tr('Take this column off'),
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                  ),
                  textDirection: isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                tr('Its area goes to the columns around it.'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 8.5,
                  color: context.palette.mutedDeep,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _warning(LayoutWarning w) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            w.severe ? Icons.error_outline : Icons.info_outline,
            size: 13,
            color: w.severe ? context.palette.fail : context.palette.muted,
          ),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              trf(w.template, w.args),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10,
                height: lineHeight(1.45),
                color: w.severe
                    ? context.palette.fail
                    : context.palette.inkSoft,
              ),
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
        ],
      ),
    );
  }

  Widget _takeIt(LayoutSuggestion s) {
    // Every shape transfers. A rectangle on the axes becomes the model's X and Y
    // spans; anything else - an L, a triangle, a grid turned off the axes -
    // transfers as the columns themselves, each with its own coordinate, which
    // is what the model now holds.
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => Navigator.of(context).pop<LayoutSuggestion>(s),
        style: OutlinedButton.styleFrom(
          foregroundColor: MColors.selection,
          side: BorderSide(color: MColors.selection.withValues(alpha: 0.7)),
          padding: const EdgeInsets.symmetric(vertical: 13),
        ),
        child: Text(
          s.fitsModelGrid
              ? tr('Take this grid into the model')
              : tr('Take this grid into the model as its own columns'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: track(0.4),
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
      ),
    );
  }

  // --------------------------------------------------------------- columns --

  List<Widget> _columns(LayoutSuggestion? s) {
    if (s == null) {
      return [
        Text(
          tr('No grid yet: the inputs above are not complete.'),
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
      ];
    }
    return [
      SectionLabel(tr('EVERY COLUMN'), trailing: '${_columnsOf(s).length}'),
      const SizedBox(height: 4),
      Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              tr('No.'),
              style: _head(),
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('kind'),
              style: _head(),
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('x, y'),
              style: _head(),
              textAlign: TextAlign.right,
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('carries'),
              style: _head(),
              textAlign: TextAlign.right,
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('live'),
              style: _head(),
              textAlign: TextAlign.right,
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            ),
          ),
          if (s.levelDropM > 0)
            Expanded(
              flex: 3,
              child: Text(
                tr('base'),
                style: _head(),
                textAlign: TextAlign.right,
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      for (final c in _columnsOf(s))
        InkWell(
          onTap: () => setState(() {
            _selected = c.id;
            _tab = 0;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.palette.fill.withValues(alpha: 0.07),
                ),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    c.id,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.id == _selected
                          ? MColors.selection
                          : context.palette.ink,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    tr(c.kind),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10,
                      color: context.palette.inkSoft,
                    ),
                    textDirection: isArabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    '${c.at.x.toStringAsFixed(2)}, ${c.at.y.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: _value(),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    '${c.tributaryM2.toStringAsFixed(2)} m²',
                    textAlign: TextAlign.right,
                    style: _value(),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    '${c.liveLoadKN.toStringAsFixed(0)} kN',
                    textAlign: TextAlign.right,
                    style: _value(),
                  ),
                ),
                if (s.levelDropM > 0)
                  Expanded(
                    flex: 3,
                    child: Text(
                      '−${c.levelOffsetM.abs().toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: _value(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      SizedBox(height: 12),
      Text(
        tr(
          'Areas are the Voronoi cell of each column clipped to the plot, so they add up to the plot area rather than '
          'being assumed from the bay. The live load is the only load this module has; the dead load belongs to the '
          'loads screen.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 10,
          height: lineHeight(1.45),
          color: context.palette.mutedDeep,
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      ),
    ];
  }

  TextStyle _head() => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
    fontSize: 8.5,
    letterSpacing: track(1.2),
    fontWeight: FontWeight.w700,
    color: context.palette.muted,
  );

  TextStyle _value() => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
    fontSize: 10.5,
    color: context.palette.ink,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  // ------------------------------------------------------------------- why --

  List<Widget> _why(LayoutSuggestion? s) {
    if (s == null) {
      return [
        Text(
          tr('No grid yet: the inputs above are not complete.'),
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          ),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        ),
      ];
    }
    final gov = s.governingPanel;
    return [
      // Three conditions on the slab, kept apart because they are three clauses:
      // Eq 4-82 for the bending, the a/divisor minimum of chapter six, and the
      // L/t of table (4-10) that decides whether a deflection calculation can be
      // dropped. cl. 4-3-1-3(d) sends the minimum thickness back to chapter six,
      // so the table does not stand in place of the other two.
      SectionLabel(
        tr('THICKNESS: THREE CONDITIONS'),
        trailing: tr('governing panel'),
      ),
      const SizedBox(height: 6),
      _condition(
        tr('cl 4-3-1-3 · table (4-10), L/t at fy = 420'),
        s.worstWaiverMm > 0
            ? '${s.worstWaiverMm.toStringAsFixed(0)} mm'
            : tr('not applicable'),
        s.waiverFyCorrectionPending
            ? trf(kWaiverFyCorrectionNote, [
                (s.input.fyMpa ?? 0).toStringAsFixed(0),
                // No fallback grade: this note is only printed when the
                // project's steel grade differs from the table's 420, so the
                // number is the project's own. A missing one prints «—».
                (s.input.fyMpa == null
                    ? '—'
                    : (0.40 + s.input.fyMpa! / 700).toStringAsFixed(3)),
              ])
            : s.anyOutsideWaiver
            ? tr('a panel is outside the table: the deflection is calculated')
            : (s.input.slabThicknessMm ?? 0) >= s.worstWaiverMm
            ? tr('within cl 4-3-1-3 (L/t): this thickness carries it')
            : trf(
                '{0} mm carries it without a deflection calculation; at {1} mm the deflection is calculated',
                [
                  s.worstWaiverMm.toStringAsFixed(0),
                  (s.input.slabThicknessMm ?? 0).toStringAsFixed(0),
                ],
              ),
      ),
      _condition(
        tr('cl 6-2-1-3-2 · a/divisor'),
        gov == null ? '—' : '${gov.ratioThicknessMm.toStringAsFixed(0)} mm',
        tr('never below 80 mm (cl 6-2-1-2-1 item 3 (p.6-4))'),
      ),
      _condition(
        tr('cl 4-3-1-3-2 · Eq 4-82'),
        gov == null || !gov.waiverApplies
            ? '—'
            : '${gov.eqThicknessMm.toStringAsFixed(0)} mm',
        gov != null && gov.shortSpanM >= kCodeSpanLimitM
            ? tr('at or over 6 m the equation is out of its licence')
            : tr('spans under 6 m'),
      ),
      if (s.anyAtSixMetreBoundary)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            tr(
              'A panel sits at exactly 6.00 m, where the clause is not consistent: para (a) says under 6 m, para (d) says over 6 m, and the table title says up to 6 m. It is on the limit - check the deflection calculation.',
            ),
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              height: 1.45,
              color: MColors.review,
            ),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          ),
        ),
      const SizedBox(height: 14),
      SectionLabel(tr('ORIENTATIONS TRIED'), trailing: '${s.trials.length}'),
      const SizedBox(height: 8),
      for (final t in s.trials)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: Text(
                  '${t.angleDeg.toStringAsFixed(1)}°',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10.5,
                    color: context.palette.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  trf('{0} columns', ['${t.columns}']),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10.5,
                    fontWeight: (t.angleDeg - s.angleDeg).abs() < 0.05
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: (t.angleDeg - s.angleDeg).abs() < 0.05
                        ? context.palette.inkSoft
                        : context.palette.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  textDirection: isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                ),
              ),
              Text(
                '${t.longestBayM.toStringAsFixed(2)} m',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 9.5,
                  color: context.palette.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      SizedBox(height: 6),
      Text(
        tr(
          'The grid direction is the one that needs the fewest columns after the spacing limit is applied, among the '
          'directions of the plot\'s own edges. Every direction tried is listed with what it would cost, so the '
          'choice can be argued with.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.45),
          color: context.palette.mutedDeep,
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      ),
      const SizedBox(height: 16),
      SectionLabel(tr('WHY THIS GRID'), trailing: '${s.reasons.length}'),
      SizedBox(height: 10),
      for (final r in s.reasons) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trf(r.template, r.args),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11,
                  height: lineHeight(1.5),
                  color: context.palette.ink,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
              SizedBox(height: 3),
              Text(
                // The source line is a sentence like any other ('computed',
                // 'engineering origin (geometry)'), so it goes through the
                // dictionary; a clause or a page inside it stays Latin.
                tr(r.source),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 8.5,
                  letterSpacing: track(0.5),
                  color: MColors.muted.withValues(alpha: 0.9),
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 4),
      SectionLabel(tr('WHAT THIS MODULE DOES NOT DO'), trailing: null),
      SizedBox(height: 8),
      Text(
        tr(
          'It does not design a column, a beam, a footing or a slab, and it does not claim the layout is safe: it '
          'proposes where the supports go and checks each bay against the slab thickness you entered. Column sizes, '
          'reinforcement, punching and settlement belong to their own modules. Live loads come from the load code, '
          'which this app does not carry, so the live load is your number, not ours.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 10.5,
          height: lineHeight(1.5),
          color: context.palette.inkSoft,
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      ),
    ];
  }
}
