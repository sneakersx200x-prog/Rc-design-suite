import 'package:flutter/material.dart';

import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'member_graph.dart';
import 'app_state.dart';
import 'beams_store.dart';
import 'building_model.dart';
import 'columns_store.dart';
import 'plan_editor.dart';
import 'plan_topology.dart';
import 'wall_engine.dart';
import 'walls_store.dart';

/// The plan, drawn by hand, inside the plan tab.
///
/// The walls the project already holds are on the surface when it opens, and a
/// line he draws and calls a wall is written back to the same list the walls
/// screen reads: the plan is a second view of the data, not a second copy of
/// it. A column or a beam is not written yet - the grid places the columns -
/// and the section says so rather than pretending the line went somewhere.
class PlanDrawSection extends StatefulWidget {
  const PlanDrawSection({
    super.key,
    this.height = 220,
    this.metresAcross = 20,
    this.metresDeep = 15,
    this.gridColumns = const [],
  });

  final double height;

  /// The footprint the surface is a plan of. The project's own, so the grid is
  /// his building and not a sheet with room to spare.
  final double metresAcross, metresDeep;

  /// The columns the grid puts on the plan, drawn where they stand. The project
  /// stores only the columns he placed by hand, so a model whose columns come
  /// from the grid drew an empty plan under a line that counted them.
  final List<PlanColumnMark> gridColumns;

  @override
  State<PlanDrawSection> createState() => _PlanDrawSectionState();
}

class _PlanDrawSectionState extends State<PlanDrawSection> {
  /// The walls the project holds, as lines on the surface.
  List<PlanDrawnLine> _fromProject = const [];

  /// The lines he has drawn since the section opened.
  List<PlanDrawnLine> _drawn = const [];

  /// The columns the project holds, as marks on the surface.
  List<PlanColumnMark> _fromProjectColumns = const [];

  /// The point the last hold left, which is where a column would stand.
  Offset? _point;

  String? _note;

  /// The surface, so the section's own buttons can take a line back and put it
  /// back: the buttons are his, the lines are the surface's.
  final GlobalKey<PlanEditorState> _editorKey = GlobalKey<PlanEditorState>();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final placed = projectColumns() ?? const <ColumnInput>[];
    _fromProjectColumns = placed.isEmpty
        ? widget.gridColumns
        : [
            for (final c in placed)
              PlanColumnMark(at: Offset(c.x, c.y), id: c.id),
          ];
    final walls = projectWalls() ?? const <WallInput>[];
    _fromProject = [
      for (final w in walls)
        if (w.x0 != null && w.y0 != null && w.x1 != null && w.y1 != null)
          PlanDrawnLine(
            a: Offset(w.x0!, w.y0!),
            b: Offset(w.x1!, w.y1!),
            kind: PlanLineKind.wall,
          ),
      // The members he drew: on the surface with the walls, drawn dashed, so a
      // member is not read as a wall on the plan he draws on.
      for (final b in projectBeams() ?? const <BeamInput>[])
        PlanDrawnLine(
          a: Offset(b.x0, b.y0),
          b: Offset(b.x1, b.y1),
          kind: PlanLineKind.beam,
        ),
    ];
  }

  /// Writes the last line as a wall: the same row the walls screen designs,
  /// with the place it was drawn at and the defaults a new row starts with.
  void _writeWall() {
    final line = _drawn.isEmpty ? null : _drawn.last;
    if (line == null) return;
    final walls = projectWalls() ?? const <WallInput>[];
    // One row at a time, read at the moment of the write: the walls screen
    // writes the same key, and a list held across screens loses a row. And the
    // name comes from the store, not from how many rows it holds: a project
    // with W1 to W4 and W6 has five rows, and the fifth row's name is W6 - a
    // wall somebody designed, which a line drawn here would replace.
    final row = wallFromLine(line, nextWallId());
    saveWallRow(row);
    // A write with no project open is a write nowhere, and the section says so
    // rather than reporting a wall that is not there.
    final after = projectWalls();
    if (after == null || after.length == walls.length) {
      setState(() {
        _note = tr('no project open: the wall was not written');
      });
      return;
    }
    setState(() {
      _drawn = const [];
      _note = trf('written as {0}, {1} m long', [
        row.id,
        line.lengthM.toStringAsFixed(2),
      ]);
      _reload();
    });
    // The line is the project's now: the surface shows what the project holds,
    // so undo cannot take back a wall that is already written.
    _editorKey.currentState?.reset(_fromProject);
  }

  void _notStored(PlanLineKind kind) {
    setState(() {
      _note = kind == PlanLineKind.column
          ? tr('the grid places the columns: a drawn column is not stored yet')
          : tr(
              'the beams run between the columns: a drawn beam is not stored yet',
            );
    });
  }

  /// What the drawn lines make: the loop they close, or the first place they do
  /// not close, with the distance across the gap.
  PlanTopology get _topology => analysePlan([
    for (final l in _drawn)
      PlanSegment(PlanPoint(l.a.dx, l.a.dy), PlanPoint(l.b.dx, l.b.dy)),
  ]);

  /// Writes every side of the closed outline as a wall, so the plan the
  /// engineer drew is the plan the 3D stands on.
  void _writeOutline() {
    final t = _topology;
    if (t.loops.isEmpty) return;
    final walls = projectWalls() ?? const <WallInput>[];
    final loop = t.loops.first;
    final added = <WallInput>[];
    for (var i = 0; i < loop.points.length; i++) {
      final a = loop.points[i];
      final b = loop.points[(i + 1) % loop.points.length];
      final line = PlanDrawnLine(
        a: Offset(a.x, a.y),
        b: Offset(b.x, b.y),
        kind: PlanLineKind.wall,
      );
      final row = wallFromLine(line, nextWallId());
      added.add(row);
      // Each side is its own row, written on its own: the same store call the
      // walls screen makes, so neither can write over the other's row.
      saveWallRow(row);
    }
    final after = projectWalls();
    if (after == null || after.length == walls.length) {
      setState(() => _note = tr('no project open: the wall was not written'));
      return;
    }
    setState(() {
      _drawn = const [];
      _note = trf('written as {0} walls, the outline as drawn', [
        '${added.length}',
      ]);
      _reload();
    });
    _editorKey.currentState?.reset(_fromProject);
  }

  /// The next member name: D1, D2 ... counted from the names the project holds.
  /// Writes the last line as a member of the project: a row of its own, not a
  /// grid beam generated from the spans. This is the only thing that can reach a
  /// column the grid does not place.
  void _writeBeam() {
    final line = _drawn.isEmpty ? null : _drawn.last;
    if (line == null) return;
    final held = projectBeams() ?? const <BeamInput>[];
    final id = nextBeamId();
    saveBeamRow(
      BeamInput(
        id: id,
        x0: line.a.dx,
        y0: line.a.dy,
        x1: line.b.dx,
        y1: line.b.dy,
      ),
    );
    final after = projectBeams();
    if (after == null || after.length == held.length) {
      setState(() => _note = tr('no project open: the member was not written'));
      return;
    }
    setState(() {
      _drawn = const [];
      _note = trf('written as {0}, {1} m long', [
        id,
        line.lengthM.toStringAsFixed(2),
      ]);
    });
    _reload();
    _editorKey.currentState?.reset(_fromProject);
  }

  /// What the members he drew reach: every end on a column, or the first end
  /// that stands on nothing, by coordinate. The frame work reads this graph, and
  /// it must not be told a member is connected when it is not.
  String? _membersLine() {
    final g = memberGraph(AppState.instance.model);
    if (g == null) return null;
    if (g.gaps.isEmpty) {
      return trf('members drawn: {0}, every end on a column', [
        '${g.members.length}',
      ]);
    }
    final gap = g.gaps.first;
    return trf(
      'the member {0} ends at ({1}, {2}) with no column there: nothing carries '
      'that end',
      [gap.member, gap.x.toStringAsFixed(2), gap.y.toStringAsFixed(2)],
    );
  }

  /// The next column name: P1, P2 ... counted from the names the project holds,
  /// so a column deleted and another placed does not reuse the old name.
  String _nextColumnId() {
    var most = 0;
    for (final c in projectColumns() ?? const <ColumnInput>[]) {
      final n = int.tryParse(c.id.replaceFirst(RegExp('^P'), ''));
      if (n != null && n > most) most = n;
    }
    return 'P${most + 1}';
  }

  /// Writes the point he held as a column of the project: the same row the
  /// drawing reads back, and the same key the model reads the columns from.
  void _writeColumn() {
    final at = _editorKey.currentState?.lastPoint;
    if (at == null) return;
    final held = projectColumns() ?? const <ColumnInput>[];
    final id = _nextColumnId();
    saveColumnRow(ColumnInput(id: id, x: at.dx, y: at.dy));
    final after = projectColumns();
    if (after == null || after.length == held.length) {
      setState(() => _note = tr('no project open: the column was not written'));
      return;
    }
    setState(() {
      _note = trf('placed as {0} at ({1}, {2})', [
        id,
        at.dx.toStringAsFixed(2),
        at.dy.toStringAsFixed(2),
      ]);
    });
    _editorKey.currentState?.clearPoint();
    _reload();
  }

  /// Takes the last column the plan placed back out. A column placed by mistake
  /// and impossible to remove is a column he has to live with in his schedule.
  void _removeLastColumn() {
    final held = projectColumns() ?? const <ColumnInput>[];
    if (held.isEmpty) return;
    deleteColumnRow(held.last.id);
    setState(() => _note = trf('{0} removed', [held.last.id]));
    _reload();
  }

  /// The line under the surface: what the drawing makes, in numbers.
  Widget _shapeLine(Palette p) {
    final t = _topology;
    if (_drawn.isEmpty) return const SizedBox.shrink();
    if (t.junctions.isNotEmpty) {
      final j = t.junctions.first;
      return Text(
        trf(
          'not decided: {0} walls meet at ({1}, {2}). Draw the outline through two of them and this line says which.',
          [
            '${t.junctions.length}',
            j.x.toStringAsFixed(2),
            j.y.toStringAsFixed(2),
          ],
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: p.error,
        ),
      );
    }
    if (t.gaps.isNotEmpty) {
      final g = t.gaps.first;
      return Text(
        trf('not closed: a gap of {0} m between ({1}, {2}) and ({3}, {4})', [
          g.nearestM.toStringAsFixed(2),
          g.at.x.toStringAsFixed(2),
          g.at.y.toStringAsFixed(2),
          (g.nearest?.x ?? g.at.x).toStringAsFixed(2),
          (g.nearest?.y ?? g.at.y).toStringAsFixed(2),
        ]),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: p.error,
        ),
      );
    }
    final loop = t.loops.first;
    return Text(
      trf('closed outline: {0} sides, {1} m2', [
        '${loop.points.length}',
        loop.areaM2.toStringAsFixed(2),
      ]),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: p.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The drawing surface is the drawing sheet, not the screen's theme: it
    // takes the sheet palette, which is black. It used to take the design
    // system's dark palette - the navy one - so the same drawing came out navy
    // in this surface and black in the full-screen editor.
    final p = SheetPalette.cad.asPalette;
    final pending = _drawn.isEmpty ? null : _drawn.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: p.textSecondary.withValues(alpha: 0.35),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: PlanEditor(
                key: _editorKey,
                initial: _fromProject,
                initialColumns: _fromProjectColumns,
                columnSideM: AppState.instance.model.columnSideM,
                metresAcross: widget.metresAcross,
                metresDeep: widget.metresDeep,
                onChanged: (lines) => setState(() => _drawn = lines),
                onPoint: (at) => setState(() => _point = at),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // What the drawing is, before what the last line could be: a closed
        // outline, or the gap that stops it being one.
        if (_drawn.isNotEmpty) ...[
          _shapeLine(p),
          const SizedBox(height: 6),
          if (_topology.loops.isNotEmpty && _topology.gaps.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _kindChip(
                p,
                tr('write the outline'),
                () => _writeOutline(),
              ),
            ),
        ],
        if (_point != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  trf('the point is at ({0}, {1}) m: place a column here?', [
                    _point!.dx.toStringAsFixed(2),
                    _point!.dy.toStringAsFixed(2),
                  ]),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                _kindChip(p, tr('column'), () => _writeColumn()),
              ],
            ),
          ),
        if (pending != null)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                trf('the line is {0} m: what is it?', [
                  pending.lengthM.toStringAsFixed(2),
                ]),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              _kindChip(p, tr('wall'), () => _writeWall()),
              _kindChip(p, tr('column'), () => _notStored(PlanLineKind.column)),
              _kindChip(p, tr('beam'), () => _writeBeam()),
            ],
          )
        else
          Text(
            _note ?? _wallsLine(),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        if (_membersLine() != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _membersLine()!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color:
                    (memberGraph(AppState.instance.model)?.gaps.isEmpty ?? true)
                    ? p.textSecondary
                    : p.error,
              ),
            ),
          ),
        // The source of the columns, said every time: the grid, or the grid and
        // the drawing. A model that switched source without saying so is a
        // building nobody can name.
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _columnsLine(),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 8,
            children: [
              _kindChip(
                p,
                tr('undo'),
                () => setState(() => _editorKey.currentState?.undo()),
                enabled: _editorKey.currentState?.canUndo ?? false,
              ),
              _kindChip(
                p,
                tr('finish outline'),
                () => setState(() => _editorKey.currentState?.endChain()),
                enabled: _editorKey.currentState?.chainOpen ?? false,
              ),
              if ((projectColumns() ?? const <ColumnInput>[]).isNotEmpty)
                _kindChip(
                  p,
                  trf('remove {0}', [
                    (projectColumns() ?? const <ColumnInput>[]).last.id,
                  ]),
                  () => setState(() => _removeLastColumn()),
                ),
              _kindChip(
                p,
                tr('redo'),
                () => setState(() => _editorKey.currentState?.redo()),
                enabled: _editorKey.currentState?.canRedo ?? false,
              ),
            ],
          ),
        ),
        if (pending != null && _note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _note!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
      ],
    );
  }

  /// What is on the surface and what the project holds, counted apart: a wall
  /// with no place is still in the project and is not drawn here, and a label
  /// that calls the drawing the project is a label that lies about the rest.
  String _wallsLine() {
    final stored = (projectWalls() ?? const <WallInput>[]).length;
    final drawn = _fromProject.length;
    if (drawn == stored) {
      return trf('{0} walls in this project, drawn above', ['$drawn']);
    }
    return trf(
      '{0} of {1} walls are placed on the plan: the rest have no place yet',
      ['$drawn', '$stored'],
    );
  }

  /// Which source the columns come from, said in words: the grid, or the grid
  /// and the drawing. A model that quietly switched source is a building nobody
  /// can name, so the screen names it every time.
  String _columnsLine() {
    final m = AppState.instance.model;
    final grid = m.columns.length;
    final drawn = m.drawnColumns ?? const <DrawnColumn>[];
    final placed = projectColumns() ?? const <ColumnInput>[];
    if (placed.isEmpty) {
      return trf('columns from the grid: {0}', ['$grid']);
    }
    if (drawn.isEmpty) {
      // He placed one and it is the grid's own: saying nothing would leave him
      // thinking a second column was added at the same point.
      return trf(
        'columns from the grid: {0}; the {1} placed on the plan are on grid '
        'points, so none was added',
        ['$grid', '${placed.length}'],
      );
    }
    return trf('columns: {0} from the grid, {1} placed on the plan', [
      '$grid',
      '${drawn.length}',
    ]);
  }

  Widget _kindChip(
    Palette p,
    String label,
    VoidCallback tap, {
    bool enabled = true,
  }) => GestureDetector(
    onTap: enabled ? tap : null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: p.textPrimary.withValues(alpha: enabled ? 0.06 : 0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: p.textPrimary.withValues(alpha: enabled ? 0.25 : 0.12),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: p.textPrimary.withValues(alpha: enabled ? 1 : 0.35),
        ),
      ),
    ),
  );
}

/// The wall a drawn line becomes: the row the walls screen designs, with the
/// place it was drawn at and the defaults a new row starts with. Its length is
/// the line's own, in millimetres, so the drawing and the design cannot
/// disagree about how long the wall is.
/// A wall row from a line drawn on the sheet.
///
/// The thickness and the height are the drawing's and the project's, not two
/// numbers baked in here: a wall drawn at 250 mm was written as 200 mm, so the
/// engine solved a wall that was not the one on the sheet, and a wall in a
/// project whose storey is 3.1 m was designed as a 3.0 m wall. The defaults
/// stay for the callers that have no sheet behind them.
WallInput wallFromLine(
  PlanDrawnLine line,
  String id, {
  String? layer,
  double? thicknessMm,
  double? heightMm,
  int? level,
}) => WallInput(
  id: id,
  level: level,
  layer: layer,
  x0: line.a.dx,
  y0: line.a.dy,
  x1: line.b.dx,
  y1: line.b.dy,
  t: thicknessMm ?? 200,
  length: line.lengthM * 1000,
  height: heightMm ?? 3000,
  lf: heightMm ?? 3000,
  bracing: 1,
  support: 1,
  rhoPct: 0.6,
  puKn: 0,
  m2Knm: 0,
  m1Knm: 0,
  k: 0.8,
);
