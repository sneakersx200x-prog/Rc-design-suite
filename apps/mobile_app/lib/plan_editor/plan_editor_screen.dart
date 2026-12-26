// The plan editor: its own screen, its own workspace.
//
// He asked for the plan to be drawn the way a drawing is drawn, not filled in
// field by field: a wall is two taps, a column is one, the grid and the wall
// ends catch the point, the dimension is on the sheet while he draws, and undo,
// zoom and pan are where his hand already is. So this screen has no scrolling
// form: the sheet fills it, the tools sit over the sheet, and the numbers sit
// under it.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../building_model.dart';
import '../design/building_3d.dart';
import '../design/site_geometry.dart';
import '../beams_store.dart';
import '../columns_store.dart';
import '../drawing_units.dart';
import '../design/tokens.dart';
import '../l10n.dart';
import '../load_chain.dart' show SlabOpening;
import '../plan_draw_section.dart' show wallFromLine;
import '../plan_editor.dart' show PlanDrawnLine, PlanLineKind;
import '../wall_engine.dart';
import '../walls_store.dart';
import 'plan_canvas.dart';
import 'plan_doc.dart';
import 'plan_geometry.dart';
import 'plan_outline.dart';
import 'plan_layers.dart';
import 'plan_members_panel.dart';
import 'plan_to_model.dart';
import '../dxf/dxf_document.dart' show dxfBytes;
import '../dxf/dxf_export_button.dart';
import '../dxf/plan_dxf.dart';

/// Tracking in the app's own face. Arabic is a joined script: letter spacing
/// pulls the joins apart and the word reads as broken letters, so the spacing a
/// Latin label can carry is zero in Arabic. One function so every label on the
/// sheet answers the same way.
double planTracking(double latin) => isArabic ? 0 : latin;

/// The sheet's family and its Arabic fallback, in one place.
///
/// These two lines were copied twenty-one times in this file, and one copy had
/// lost the fallback - so the one label that is a number today would have been
/// empty boxes the day someone translated it. A style that needs a different
/// family is a style that should say why in a comment; nothing on this sheet
/// does.
TextStyle _manrope(TextStyle s) => s.copyWith(
  fontFamily: 'Manrope',
  fontFamilyFallback: const [
    'IBMPlexSansArabic',
    'NotoSansMath',
    'NotoSansArabic',
  ],
);

class PlanEditorScreen extends StatefulWidget {
  const PlanEditorScreen({super.key, required this.initial, this.onChanged});

  final PlanDoc initial;

  /// Called on every edit, so a drawing survives leaving the screen by any
  /// route, not only the one button that returns it.
  final ValueChanged<PlanDoc>? onChanged;

  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  late final PlanHistory _history = PlanHistory(
    // The project's own list when the caller has nothing: the screen opens on
    // what was saved, and the store is the only thing that survives a restart.
    widget.initial.isEmpty
        ? _PlanEditorScreenState.docFromStore()
        : widget.initial,
  );

  PlanTool _tool = PlanTool.wall;
  PlanViewport _viewport = const PlanViewport(pxPerM: 40);
  SnapSettings _snap = const SnapSettings();
  Offset? _anchor;
  Offset? _cursorRaw;
  SnapHit? _snapHit;
  String? _selectedId;
  double _wallThicknessM = 0.25;
  double _columnSizeM = 0.50;
  double _beamWidthM = 0.25;

  Size _canvasSize = Size.zero;
  String? _note;

  /// The control the note carries when the note is a dead end otherwise: a
  /// screen that takes work and refuses to store it is the screen telling him
  /// to go and find another one.
  String? _noteActionLabel;
  VoidCallback? _noteAction;
  bool _makingProject = false;
  final Set<PlanLayer> _hidden = <PlanLayer>{};
  final Set<PlanLayer> _locked = <PlanLayer>{};

  /// Whether his hand has set the view.
  ///
  /// The screen fits the drawing to the sheet while the view is still the
  /// screen's to choose, and it keeps doing that when the sheet changes size:
  /// the 3D going on beside it takes half the height, and a plan fitted to the
  /// full height is off the bottom of the half. But once he has panned, pinched
  /// or zoomed, the view is his. A layout change then leaves it alone - taking
  /// his zoom away the moment the sheet is resized is the screen undoing his
  /// hand. Fit puts it back in the screen's hands, which is what Fit means.
  bool _viewIsHis = false;

  /// Whether the 3D of the drawing is on the sheet beside it.
  ///
  /// It reads the drawing itself, not the saved project, so it is the same
  /// building he is drawing: every edit rebuilds it, and a wall he has just put
  /// down is in it before the stroke is finished.
  bool _show3d = false;

  /// Whether the members' list is open under the sheet. It is the same list
  /// the drawing is: a member tapped on the sheet is lit there, and a row
  /// tapped there is lit on the sheet.
  bool _showMembers = false;

  /// The storey the sheet is showing. The drawing holds every storey; a sheet
  /// is one of them, the way a drawing of a building is a stack of plans.
  int _level = 0;

  /// The camera of the 3D: his hand turns the building, and the drawing under
  /// it does not move because the building was turned.
  double _camYaw = -20 * math.pi / 180;
  double _camPitch = Building3DPainter.defaultPitch;
  double _camZoom = 1;
  Offset _camPan = Offset.zero;

  /// The zoom when the two fingers went down. A pinch reports its scale from
  /// the start of the gesture, so multiplying by it every frame compounds:
  /// two small pinches zoomed far more than one big one of the same size.
  double _camZoomAtStart = 1;
  final GlobalKey _preview3dKey = GlobalKey();

  /// The list of what this screen does not do yet, opened by a tap: a screen
  /// that reads out its own gaps every time it opens greets him with what is
  /// missing instead of with the sheet.
  bool _showMissing = false;

  PlanDoc get _doc => _history.doc;

  /// The drawing as the sheet shows it: one storey, and only what can be
  /// picked on it. What is written to the project is the whole drawing.
  PlanDoc get _sheetDoc => _doc.onLevel(_level);

  static const List<double> _wallSteps = [0.12, 0.20, 0.25, 0.30];
  static const List<double> _columnSteps = [0.30, 0.40, 0.50, 0.60];
  static const List<double> _gridSteps = [0.25, 0.50, 1.00];

  /// The drawing the project holds, read from its own list: the screen opens on
  /// what was saved, not on what the last session kept in memory. A wall drawn
  /// and not written is a wall that is not there after a restart, and a screen
  /// that shows it anyway is a screen that lies about its own file.
  static PlanDoc docFromStore() {
    var doc = PlanDoc.empty;
    for (final w in projectWalls() ?? const <WallInput>[]) {
      if (!w.placed) continue;
      doc = doc.addWall(
        Offset(w.x0!, w.y0!),
        Offset(w.x1!, w.y1!),
        thicknessM: (w.t ?? 200) / 1000,
        level: w.level ?? 0,
      );
      doc = doc.withStoreId(doc.walls.last.id, w.id);
    }
    for (final c in projectColumns() ?? const <ColumnInput>[]) {
      doc = doc.addColumn(Offset(c.x, c.y), sizeM: 0.50, level: c.level ?? 0);
      doc = doc.withColumnStoreId(doc.columns.last.id, c.id);
    }
    for (final o in AppState.instance.openings) {
      doc = doc.addOpening(
        Offset(o.x0, o.y0),
        Offset(o.x1, o.y1),
        level: o.level,
      );
    }
    return doc;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initial.isEmpty) {
      // A new drawing opens on a 12 x 8 m sheet, so the first wall has somewhere
      // to go and the grid is visible before anything is drawn.
      _viewport = const PlanViewport(pxPerM: 34, origin: Offset(30, 240));
    }
  }

  /// Writes one wall into the project and records the name the project gave
  /// it. The drawing's own id stays the drawing's: a line drawn on a sheet must
  /// never take the name of a wall somebody designed.
  void _storeWall(String id) => _syncRun(id);

  /// Writes one run where it belongs: a run on the beams layer is a member and
  /// goes to the members' list, a run on the walls layer is a wall. The layer
  /// is the only thing that decides, so there is no way to write a beam as a
  /// wall or a wall as a beam.
  void _syncRun(String id, {bool asNew = false}) {
    final run = _doc.runById(id);
    if (run == null) return;
    if (run.isBeam) {
      _syncBeam(run, asNew: asNew);
    } else {
      _syncWall(id, asNew: asNew);
    }
  }

  /// Writes one member to the project's own list of members, with the name that
  /// list gives it. A member that moves is the same member.
  void _syncBeam(PlanRun run, {bool asNew = false}) {
    final held = asNew ? null : run.storeId;
    final name = held ?? nextBeamId();
    saveBeamRow(
      BeamInput(
        id: name,
        x0: run.a.dx,
        y0: run.a.dy,
        x1: run.b.dx,
        y1: run.b.dy,
        widthMm: run.thicknessM * 1000,
        level: run.level,
      ),
    );
    final after = projectBeams() ?? const <BeamInput>[];
    if (!after.any((b) => b.id == name)) {
      _refuse(
        tr('no project open: the member is not saved yet'),
        action: tr('Make a project'),
        onAction: _makeProject,
      );
      return;
    }
    if (held == null) _commit(_doc.withStoreId(run.id, name));
    _adoptBeamWidth();
  }

  /// The width the frame builds to, taken from the beam he drew.
  ///
  /// The model holds one beam width, and the drawing is the specification: a
  /// member drawn at 300 that the frame builds at 250 is a drawing that lies.
  /// So a drawn width becomes the model's width, and the sheet says it did. Two
  /// members at two widths cannot both win, and that is said rather than
  /// quietly settled by whichever was drawn first.
  void _adoptBeamWidth() {
    // The sheet is the specification, so the widths are read off the drawing
    // and not off the rows it wrote: a row is the last thing saved, the sheet
    // is what he is looking at.
    final widths = <double>{
      for (final r in _doc.beams)
        if (r.thicknessM > 0.01) (r.thicknessM * 1000).roundToDouble() / 1000,
    };
    if (widths.isEmpty) return;
    if (widths.length > 1) {
      setState(
        () => _note = trf(
          'the frame holds one beam width, and the members you drew are {0} mm '
          'and {1} mm',
          [
            (widths.reduce(math.min) * 1000).round().toString(),
            (widths.reduce(math.max) * 1000).round().toString(),
          ],
        ),
      );
      return;
    }
    final w = widths.single;
    final held = AppState.instance.model.beamWidthM;
    if ((held - w).abs() < 0.0005) return;
    AppState.instance.touch('model', 'beamWidthM', w);
    setState(
      () => _note = trf(
        'the frame now builds {0} mm beams, from the one you '
        'drew',
        [(w * 1000).round().toString()],
      ),
    );
  }

  /// Writes one column to the project's own list, with the name that list
  /// gives it. A column that exists only on the drawing is a column that exists
  /// nowhere: the model reads the project's list, not this screen.
  void _syncColumn(String id, {bool asNew = false}) {
    final column = _doc.columnById(id);
    if (column == null) return;
    final held = asNew ? null : column.storeId;
    final name = held ?? nextColumnId();
    saveColumnRow(
      ColumnInput(
        id: name,
        x: column.at.dx,
        y: column.at.dy,
        level: column.level,
      ),
    );
    final after = projectColumns() ?? const <ColumnInput>[];
    if (!after.any((c) => c.id == name)) {
      _refuse(
        tr('no project open: the column is not saved yet'),
        action: tr('Make a project'),
        onAction: _makeProject,
      );
      return;
    }
    if (held == null) _commit(_doc.withColumnStoreId(id, name));
  }

  /// The holes belong to the project, not to this drawing.
  ///
  /// The drawing reads them from the one list that holds them and writes one
  /// change at a time - this hole added, this hole moved, this hole gone. A
  /// drawing that kept its own copy of the list and wrote the whole thing back
  /// is a drawing that brings back a hole somebody deleted while it was open,
  /// which is worse than not deleting it at all.
  void _reloadHoles() {
    final rows = AppState.instance.openings;
    _commit(
      _doc.withOpenings([
        for (var i = 0; i < rows.length; i++)
          PlanOpening(
            id: 'O${i + 1}',
            a: Offset(rows[i].x0, rows[i].y0),
            b: Offset(rows[i].x1, rows[i].y1),
            storeIndex: i,
          ),
      ]),
    );
  }

  /// Adds one hole to the list, and shows the list as it now is.
  void _addHole(Offset a, Offset b) {
    final held = [...AppState.instance.openings];
    held.add(
      SlabOpening(
        x0: math.min(a.dx, b.dx),
        y0: math.min(a.dy, b.dy),
        x1: math.max(a.dx, b.dx),
        y1: math.max(a.dy, b.dy),
        level: _level,
      ),
    );
    AppState.instance.setOpenings(held);
    _reloadHoles();
  }

  /// Moves one hole by its place in the list.
  void _moveHole(int index, Offset delta) {
    final held = [...AppState.instance.openings];
    if (index < 0 || index >= held.length) return;
    final o = held[index];
    held[index] = SlabOpening(
      x0: o.x0 + delta.dx,
      y0: o.y0 + delta.dy,
      x1: o.x1 + delta.dx,
      y1: o.y1 + delta.dy,
    );
    AppState.instance.setOpenings(held);
    _reloadHoles();
  }

  /// Takes one hole out of the list by its place in it.
  void _removeHole(int index) {
    final held = [...AppState.instance.openings];
    if (index < 0 || index >= held.length) return;
    held.removeAt(index);
    AppState.instance.setOpenings(held);
    _reloadHoles();
  }

  /// Writes one wall to the project: as its own row when it has no name there
  /// yet, and over the row it already owns when it has. A wall that moves is
  /// the same wall, so it keeps its name and its steel.
  void _syncWall(String id, {bool asNew = false}) {
    final wall = _doc.runById(id);
    if (wall == null || wall.isBeam) return;
    final held = wall.storeId;
    if (!asNew && held != null) {
      final name = held;
      saveWallRow(
        wallFromLine(
          PlanDrawnLine(a: wall.a, b: wall.b, kind: PlanLineKind.wall),
          name,
          thicknessMm: wall.thicknessM * 1000,
          heightMm: AppState.instance.model.storeyHeightM * 1000,
          level: wall.level,
        ),
      );
      return;
    }
    final row = wallFromLine(
      PlanDrawnLine(a: wall.a, b: wall.b, kind: PlanLineKind.wall),
      nextWallId(),
      thicknessMm: wall.thicknessM * 1000,
      heightMm: AppState.instance.model.storeyHeightM * 1000,
      level: wall.level,
    );
    saveWallRow(row);
    final after = projectWalls() ?? const <WallInput>[];
    if (!after.any((w) => w.id == row.id)) {
      _refuse(
        tr('no project open: the wall is not saved yet'),
        action: tr('Make a project'),
        onAction: _makeProject,
      );
      return;
    }
    _commit(_doc.withStoreId(id, row.id));
  }

  // ---- dragging a member ---------------------------------------------------
  /// The drawing as it was when the finger went down, so a drag is one edit
  /// from one starting point rather than an accumulation of frames that drifts.
  PlanDoc? _dragBase;
  Offset _dragFrom = Offset.zero;
  String? _dragId;

  /// The set being dragged, when the drag started on a picked member.
  Set<String>? _dragSet;

  void _dragBegin(String id, Offset model) {
    // A drag that starts on one of the picked members moves all of them: the
    // set is the thing the user picked, and moving one of it would silently
    // unpick the rest.
    if (_pickMany && _picked.contains(id)) _dragSet = Set<String>.of(_picked);
    _dragBase = _doc;
    _dragId = id;
    _dragFrom = model;
    _history.liveBegin();
    // A set being dragged has no single picked member, so it has no corner
    // handles: the handles correct one member, and the set is not one member.
    setState(() => _selectedId = _dragSet == null ? id : null);
  }

  void _dragTo(Offset model) {
    final base = _dragBase;
    final id = _dragId;
    if (base == null || id == null) return;
    // The move is snapped, not the finger: a member lands on the grid the
    // drawing is set out on, and an unsnapped drag puts a wall at 4.037 m.
    final step = _snap.grid ? _snap.gridStepM : 0.05;
    final raw = model - _dragFrom;
    final delta = Offset(
      (raw.dx / step).roundToDouble() * step,
      (raw.dy / step).roundToDouble() * step,
    );
    final set = _dragSet;
    final next = set != null ? base.moveMany(set, delta) : base.move(id, delta);
    if (identical(next, _doc)) return;
    _history.live(next);
    widget.onChanged?.call(next);
    setState(() {});
  }

  /// The members picked together, and whether picking several is armed.
  ///
  /// One member at a time is the drawing's everyday gesture, so picking many
  /// is a mode the user turns on: a tap that adds to a set is a different
  /// gesture from a tap that picks, and a drawing that guessed which one was
  /// meant would pick the wrong member half the time.
  final Set<String> _picked = <String>{};
  bool _pickMany = false;

  void _togglePickMany() {
    setState(() {
      _pickMany = !_pickMany;
      _picked.clear();
      if (_pickMany) {
        _tool = PlanTool.select;
        _selectedId = null;
      }
    });
  }

  void _togglePicked(String id) {
    setState(() {
      if (!_picked.remove(id)) _picked.add(id);
    });
  }

  /// The end of a member picked up: the drawing is corrected at its corners.
  ///
  /// The base is the document as it was when the finger landed, so the point
  /// follows the finger and not the frames before it: a drag that is summed
  /// frame by frame drifts, and a corner that drifts is a corner the user did
  /// not put there.
  PlanDoc? _handleBase;
  String? _handleId;
  bool _handleIsStart = false;

  void _handleBegin(String id, bool start, Offset model) {
    _handleBase = _doc;
    _handleId = id;
    _handleIsStart = start;
    _history.liveBegin();
    setState(() => _selectedId = id);
  }

  void _handleTo(Offset model) {
    final base = _handleBase;
    final id = _handleId;
    if (base == null || id == null) return;
    // The corner lands on the grid the drawing is set out on, for the same
    // reason a moved member does: a corner at 4.037 m is a corner nothing
    // lines up with.
    final step = _snap.grid ? _snap.gridStepM : 0.05;
    final at = Offset(
      (model.dx / step).roundToDouble() * step,
      (model.dy / step).roundToDouble() * step,
    );
    final next = base.withEndpoint(id, start: _handleIsStart, at: at);
    if (identical(next, _doc)) return;
    _history.live(next);
    widget.onChanged?.call(next);
    setState(() {});
  }

  void _handleEnd() {
    final id = _handleId;
    _history.liveEnd();
    _handleBase = null;
    _handleId = null;
    if (id == null) return;
    _syncRun(id);
    setState(() {});
  }

  void _dragEnd() {
    final id = _dragId;
    final set = _dragSet;
    _history.liveEnd();
    _dragBase = null;
    _dragId = null;
    _dragSet = null;
    if (set != null) {
      // Every member the drag moved is written to the project, so what the
      // sheet shows and what the project holds are the same set in the same
      // place.
      for (final each in set) {
        if (_doc.runById(each) != null) _syncRun(each);
      }
      setState(() {});
      return;
    }
    if (id == null) return;
    // What the drawing now says is what the project keeps: the same write a
    // tap makes, so a dragged wall is as saved as a drawn one.
    if (_doc.columnById(id) != null) {
      _syncColumn(id);
    } else if (_doc.openingById(id)?.storeIndex != null) {
      final o = _doc.openingById(id)!;
      _moveHole(o.storeIndex!, Offset.zero);
    } else {
      _syncRun(id);
    }
    setState(() {});
  }

  void _moveSelection(Offset delta) {
    final id = _selectedId;
    if (id == null) return;
    final hole = _doc.openingById(id);
    if (hole != null && hole.storeIndex != null) {
      _moveHole(hole.storeIndex!, delta);
      return;
    }
    _commit(_doc.move(id, delta));
    if (_doc.columnById(id) != null) {
      _syncColumn(id);
      return;
    }
    _syncRun(id);
  }

  void _copySelection() {
    final id = _selectedId;
    if (id == null) return;
    final next = _doc.duplicate(id, const Offset(0.5, 0.5));
    if (identical(next, _doc)) return;
    _commit(next);
    final made = next.runs.length > _doc.runs.length
        ? next.runs.last.id
        : next.columns.length > _doc.columns.length
        ? next.columns.last.id
        : next.openings.last.id;
    setState(() => _selectedId = made);
    if (next.columns.length > _doc.columns.length) {
      _syncColumn(made, asNew: true);
    } else {
      _syncRun(made, asNew: true);
    }
    if (next.openings.length > _doc.openings.length) {
      final o = next.openings.last;
      _addHole(o.a, o.b);
    }
  }

  void _rotateSelection() {
    final id = _selectedId;
    if (id == null) return;
    final next = _doc.rotate(id, 90);
    if (identical(next, _doc)) return;
    _commit(next);
    _syncRun(id);
  }

  void _refuse(String note, {String? action, VoidCallback? onAction}) =>
      setState(() {
        _note = note;
        _noteActionLabel = action;
        _noteAction = onAction;
      });

  /// A project for a drawing made with none open.
  ///
  /// The sheet is his to draw on the moment it opens, so the way out of "not
  /// written" cannot be "go to another screen": the editor makes the project
  /// and writes what is already on the sheet into it, and the note says what
  /// happened rather than what failed.
  Future<void> _makeProject() async {
    if (_makingProject) return;
    setState(() => _makingProject = true);
    try {
      await AppState.instance.createProject(
        name: tr('Plan'),
        xSpans: const [0.0, 6.0, 12.0],
        ySpans: const [0.0, 4.0, 8.0],
        floors: 1,
        storeyHeightM: 3.0,
      );
    } catch (_) {
      if (mounted) {
        _refuse(
          tr(
            'the project could not be created: the drawing is still only here',
          ),
          action: tr('Try again'),
          onAction: _makeProject,
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _makingProject = false);
    }
    if (!mounted) return;
    for (final r in _doc.runs) {
      _syncRun(r.id);
    }
    for (final c in _doc.columns) {
      _syncColumn(c.id);
    }
    if (mounted) {
      _refuse(
        trf('saved: the drawing is now in the project {0}', [
          AppState.instance.projectName ?? '',
        ]),
      );
    }
  }

  /// The slab the engine solves, as the sheet's own edge: the project's grid
  /// outline. Without it the sheet showed a hole with nothing around it.
  List<Offset>? _slabOutline() {
    final m = AppState.instance.model;
    final x = m.xSpans.fold<double>(0, (a, b) => a + b);
    final y = m.ySpans.fold<double>(0, (a, b) => a + b);
    if (x <= 0 || y <= 0) return null;
    return [Offset.zero, Offset(x, 0), Offset(x, y), Offset(0, y)];
  }

  /// The area the walls close, when they close one: the floor of the 3D, and
  /// the one row of the members' list that is the drawing's answer and not an
  /// element of its own.
  double? _floorArea() {
    final o = drawnOutline(_doc);
    if (o == null || o.length < 3) return null;
    var a = 0.0;
    for (var i = 0; i < o.length; i++) {
      final q = o[(i + 1) % o.length];
      a += o[i].dx * q.dy - q.dx * o[i].dy;
    }
    return a.abs() / 2;
  }

  void _commit(PlanDoc next) {
    if (identical(next, _doc)) return;
    _history.push(next);
    widget.onChanged?.call(next);
    setState(() {});
  }

  SnapHit _resolve(Offset raw) => resolveSnap(
    raw: raw,
    anchor: _anchor,
    segments: _doc.segments,
    points: _doc.snapPoints,
    // ORTHO and PERP hold a *direction*: the second point of a run is kept
    // on the first one's axis, which is what makes a wall square. A
    // rectangle is not a direction - it is two free corners - so on the hole
    // tool the right angle is off for the second corner. With it on, the
    // second corner was pulled onto the first one's axis and every hole came
    // out as a line, which the drawing then refused as too small, rightly.
    //
    // This is off for the hole tool and for nothing else: a wall, a beam and
    // a column still snap square. Do not widen it to them, and do not remove
    // it on the grounds that a snap should work everywhere - it works
    // everywhere it describes the geometry, and a rectangle is the case it
    // does not describe.
    settings: _tool == PlanTool.opening
        ? _snap.copyWith(ortho: false, perpendicular: false)
        : _snap,
    pxPerM: _viewport.pxPerM,
  );

  void _onCursor(Offset? raw) {
    setState(() {
      _cursorRaw = raw;
      _snapHit = raw == null ? null : _resolve(raw);
    });
  }

  void _onPlace(Offset raw) {
    final hit = _resolve(raw);
    final p = hit.point;
    switch (_tool) {
      case PlanTool.beam:
        if (_anchor == null) {
          setState(() {
            _anchor = p;
            _snapHit = hit;
          });
          return;
        }
        if ((p - _anchor!).distance < 0.05) {
          setState(() => _anchor = null);
          return;
        }
        final next = _doc.addBeam(
          _anchor!,
          p,
          widthM: _beamWidthM,
          level: _level,
        );
        _anchor = p;
        _selectedId = next.runs.isEmpty ? null : next.runs.last.id;
        _snapHit = hit;
        _commit(next);
        if (_selectedId != null) _syncRun(_selectedId!);
      case PlanTool.opening:
        if (_anchor == null) {
          setState(() {
            _anchor = p;
            _snapHit = hit;
          });
          return;
        }
        final a0 = _anchor!;
        _anchor = null;
        final next = _doc.addOpening(a0, p, level: _level);
        if (identical(next, _doc)) {
          setState(
            () => _note = tr('a hole that size is a slip of the finger'),
          );
          return;
        }
        _addHole(a0, p);
        setState(
          () => _selectedId = _doc.openings.isEmpty
              ? null
              : _doc.openings.last.id,
        );
      case PlanTool.wall:
        if (_anchor == null) {
          setState(() {
            _anchor = p;
            _snapHit = hit;
          });
          return;
        }
        if ((p - _anchor!).distance < 0.05) {
          setState(() => _anchor = null); // a zero-length wall is a cancel
          return;
        }
        final next = _doc.addWall(
          _anchor!,
          p,
          thicknessM: _wallThicknessM,
          level: _level,
        );
        _anchor = p; // the chain carries on from the point just placed
        _selectedId = next.walls.isEmpty ? null : next.walls.last.id;
        _snapHit = hit;
        _commit(next);
        // Written as it is drawn, one row at a time, with the name the store
        // gives it. A drawing that waits for a Save button is a drawing that
        // loses everything on the one route that does not press it.
        _storeWall(_selectedId!);
      case PlanTool.column:
        final next = _doc.addColumn(p, sizeM: _columnSizeM, level: _level);
        if (identical(next, _doc)) return; // a column already stands here
        _selectedId = next.columns.last.id;
        _commit(next);
        _syncColumn(_selectedId!);
      case PlanTool.select:
        final h = _sheetDoc.hitTest(p, tolM: 16 / _viewport.pxPerM);
        if (_pickMany) {
          if (h != null) _togglePicked(h.id);
          return;
        }
        setState(() => _selectedId = h?.id);
      case PlanTool.erase:
        // With several picked, the eraser takes the picked ones: a tap that
        // deleted one of five would leave four the user thought were gone.
        if (_picked.isNotEmpty) {
          _erasePicked();
          return;
        }
        final h = _sheetDoc.hitTest(p, tolM: 16 / _viewport.pxPerM);
        if (h == null) return;
        // A wall that carries a design is not deleted by a tap on a drawing:
        // its steel is in the schedule, and the refusal says so where the tap
        // was made.
        final run = _doc.runById(h.id);
        if (run?.storeId != null) {
          if (run!.isBeam) {
            deleteBeamRow(run.storeId!);
          } else {
            final refusal = deleteWallRow(run.storeId!);
            if (refusal != null) {
              setState(() => _note = refusal);
              return;
            }
          }
        }
        final column = _doc.columnById(h.id);
        if (column?.storeId != null) deleteColumnRow(column!.storeId!);
        if (h.kind == PlanHitKind.opening) {
          final hole = _doc.openingById(h.id);
          setState(() => _selectedId = null);
          if (hole?.storeIndex != null) _removeHole(hole!.storeIndex!);
          return;
        }
        setState(() => _selectedId = null);
        _commit(_doc.remove(h.id));
    }
  }

  /// The picked members gone, as one edit: one tap of undo brings them back.
  void _erasePicked() {
    final ids = _picked.toList();
    if (ids.isEmpty) return;
    var next = _doc;
    for (final id in ids) {
      next = next.remove(id);
    }
    if (identical(next, _doc)) return;
    setState(() {
      _picked.clear();
      _selectedId = null;
    });
    _commit(next);
  }

  void _chooseTool(PlanTool t) {
    setState(() {
      _tool = t;
      _anchor = null;
      if (t != PlanTool.select) _selectedId = null;
    });
  }

  /// A dimension he typed is the drawing's: the member grows, the sheet is
  /// redrawn, and the project's own row is written again from the new line.
  void _setLength(String id, double metres) {
    final run = _doc.runById(id);
    if (run == null) return;
    if ((run.lengthM - metres).abs() < 1e-9) return;
    _commit(_doc.withLength(id, metres));
    _syncRun(id);
    setState(() => _selectedId = id);
  }

  void _setColumnSize(String id, double metres) {
    final c = _doc.columnById(id);
    if (c == null || (c.sizeM - metres).abs() < 1e-9) return;
    _commit(_doc.withColumnSize(id, metres));
    setState(() => _selectedId = id);
  }

  /// The picked member as a box in the building, so the 3D marks the thing the
  /// sheet has picked instead of standing there unmarked beside it.
  B3Box? _selectedBox() {
    final id = _selectedId;
    if (id == null) return null;
    final run = _doc.runById(id);
    if (run != null) return _boxOfRun(run);
    final c = _doc.columnById(id);
    if (c != null) return _boxOfColumn(c);
    return null;
  }

  /// One box per kind of element, in one place: the mark on the building and
  /// the pick from the building are the same rectangle, so a tap on a wall
  /// cannot name the wall beside it.
  B3Box _boxOfRun(PlanRun run) {
    final app = AppState.instance.model;
    final storey = app.storeyHeightM;
    final floors = app.floors < 1 ? 1 : app.floors;
    final t = run.thicknessM / 2;
    final x0 = math.min(run.a.dx, run.b.dx) - t;
    final x1 = math.max(run.a.dx, run.b.dx) + t;
    final y0 = math.min(run.a.dy, run.b.dy) - t;
    final y1 = math.max(run.a.dy, run.b.dy) + t;
    return run.isBeam
        ? B3Box('beam', x0, x1, y0, y1, (floors - 1) * storey, floors * storey)
        : B3Box('wall', x0, x1, y0, y1, 0, floors * storey);
  }

  B3Box _boxOfColumn(PlanColumn c) {
    final app = AppState.instance.model;
    final storey = app.storeyHeightM;
    final floors = app.floors < 1 ? 1 : app.floors;
    final h = c.sizeM / 2;
    return B3Box(
      'column',
      c.at.dx - h,
      c.at.dx + h,
      c.at.dy - h,
      c.at.dy + h,
      0,
      floors * storey,
    );
  }

  /// What the finger found on the building, as the drawing's own element. The
  /// box is read in plan - its footprint and its kind - because the building
  /// draws a wall once per storey and the drawing keeps it once.
  String? _planIdOf(B3Box b) {
    final c = Offset((b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2);
    if (b.kind == 'column') {
      for (final k in _doc.columns) {
        if ((k.at.dx - c.dx).abs() < 0.35 && (k.at.dy - c.dy).abs() < 0.35) {
          return k.id;
        }
      }
    }
    for (final r in _doc.runs) {
      final on = nearestOnSegment(c, r.a, r.b);
      if ((on - c).distance < 0.35) return r.id;
    }
    return null;
  }

  /// A tap on the building picks the member it landed on: the direction a hand
  /// tries first, and the one this screen used to answer with nothing.
  /// The preview's painter, with the camera in force. One definition, so a tap
  /// and a drag hit the same picture.
  Building3DPainter _previewPainter() {
    final p = SheetPalette.cad;
    return Building3DPainter(
      boxes: buildBuildingBoxes(_previewModel(), yaw: _camYaw),
      yaw: _camYaw,
      pitch: _camPitch,
      zoom: _camZoom,
      pan: _camPan,
      ink: p.ink,
      soft: p.muted,
      ground: p.ground,
    );
  }

  RenderBox? get _previewBox {
    final rb = _preview3dKey.currentContext?.findRenderObject();
    return rb is RenderBox && rb.hasSize ? rb : null;
  }

  /// Whether the finger that is down picked up a member.
  bool _moving3d = false;

  /// Where the finger went down, in the preview's own coordinates.
  ///
  /// A scale gesture starts when it is recognised, not when the finger lands:
  /// by then the finger has already moved, and taking that point as the start
  /// of the drag made the member jump by the first few pixels of every drag.
  Offset? _press3d;

  /// The plan point under a screen point, on the ground.
  Offset? _planUnder(Offset global) {
    final rb = _previewBox;
    if (rb == null) return null;
    return _previewPainter().planAt(rb.globalToLocal(global), rb.size);
  }

  void _scaleStart3d(ScaleStartDetails d) {
    _camZoomAtStart = _camZoom;
    _moving3d = false;
    if (_tool != PlanTool.select) return;
    final rb = _previewBox;
    if (rb == null) return;
    final painter = _previewPainter();
    // The press point, not the point the finger has already reached: a scale
    // gesture starts when it is recognised, which is a few pixels in.
    final local = _press3d ?? rb.globalToLocal(d.focalPoint);
    final at = painter.planAt(local, rb.size);
    if (at == null) return;
    final hit = painter.pick(local, rb.size);
    // The box under the finger is often the floor plate, which is not a member.
    // When it is, the plan's own hit test answers: the point on the ground under
    // the finger, with the tolerance a tap already uses.
    final id =
        (hit == null ? null : _planIdOf(hit)) ??
        _doc.hitTest(at, tolM: 0.5)?.id;
    if (id == null) return;
    _moving3d = true;
    _dragBegin(id, at);
  }

  void _scaleEnd3d(ScaleEndDetails d) {
    if (!_moving3d) return;
    _moving3d = false;
    _dragEnd();
  }

  void _pick3d(Offset global) {
    final rb = _previewBox;
    if (rb == null) return;
    final painter = _previewPainter();
    final hit = painter.pick(rb.globalToLocal(global), rb.size);
    final id = hit == null ? null : _planIdOf(hit);
    setState(() => _selectedId = id);
  }

  void _undo() {
    if (!_history.undo()) return;
    setState(() {
      _anchor = null;
      _selectedId = null;
    });
    widget.onChanged?.call(_doc);
  }

  void _redo() {
    if (!_history.redo()) return;
    setState(() {
      _anchor = null;
      _selectedId = null;
    });
    widget.onChanged?.call(_doc);
  }

  void _zoom(double factor) {
    if (_canvasSize.isEmpty) return;
    setState(() {
      _viewIsHis = true;
      _viewport = _viewport.withScale(
        _viewport.pxPerM * factor,
        _canvasSize.center(Offset.zero),
      );
    });
  }

  void _fit() {
    if (_canvasSize.isEmpty) return;
    final b = _fitBox();
    setState(() {
      _viewport = PlanViewport.fit(b, _canvasSize);
      _viewIsHis = false;
    });
  }

  /// His fingers moved the view: a pinch, a two-finger pan or the wheel.
  void _onViewport(PlanViewport v) {
    if (v.pxPerM == _viewport.pxPerM && v.origin == _viewport.origin) return;
    setState(() {
      _viewport = v;
      _viewIsHis = true;
    });
  }

  void _onSize(Size s) {
    if (s == _canvasSize) return;
    _canvasSize = s;
    // A view he set is his: a resize is not a reason to throw it away.
    if (s.width <= 0 || _viewIsHis) return;
    // The sheet changed size under a view the screen still owns, so the
    // drawing is fitted again on the sheet it is now on - but only when the
    // change matters. The note bar under the drawing comes and goes by a dozen
    // pixels, and a plan that jumps every time a note appears is a plan that
    // cannot be drawn on. A change matters when the drawing would be shown at
    // a different size, or when it no longer fits on the sheet at all: the 3D
    // taking two fifths of the height cuts a room off at the bottom even when
    // the scale it needs is the same one it had.
    final b = _fitBox();
    // The view is taken back only when the drawing no longer fits on the sheet
    // it is on: a drawing that grew inside the view keeps the view he is
    // drawing with, and the sheet does not jump under his finger every time a
    // wall is added.
    if (_wholeOn(_viewport, b, s)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fit();
    });
  }

  /// The box the fit is measured against.
  ///
  /// Six metres square is the floor, whatever the drawing holds. Fit is the
  /// view of a whole drawing, and a drawing with one column in it is half a
  /// metre across: fitted honestly, that column fills the sheet at the last
  /// zoom the view allows, and a man who has just put his first column down
  /// sees a white slab and no plan. Six metres puts the first element on a
  /// drawing with room around it. A drawing bigger than that is its own size,
  /// exactly as before.
  PlanBox _fitBox() {
    // Fit is the view of the drawing: its own middle goes in the middle of the
    // sheet. A sheet with nothing drawn yet fits the default plan, so the first
    // wall goes down on a sheet with room around it.
    return _doc.bounds ?? const PlanBox(minX: 0, minY: 0, maxX: 12, maxY: 8);
  }

  /// Whether [v] shows the whole of [b] on a sheet [s] across.
  static bool _wholeOn(PlanViewport v, PlanBox b, Size s) {
    const edge = 1.0;
    for (final m in [
      Offset(b.minX, b.minY),
      Offset(b.maxX, b.minY),
      Offset(b.maxX, b.maxY),
      Offset(b.minX, b.maxY),
    ]) {
      final p = v.toScreen(m);
      if (p.dx < edge ||
          p.dy < edge ||
          p.dx > s.width - edge ||
          p.dy > s.height - edge) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // The drawing sheet is black, and this screen is the drawing sheet: the
    // chrome, the tools and the bars are painted on the same ground as the
    // drawing, from the one palette that says so. It used to take the ambient
    // sheet palette, which is the navy dark theme - so the canvas was black and
    // the header, the tools and the bars were navy, and the screen was two
    // screens stacked.
    final p = SheetPalette.cad;
    final drawing = _anchor != null;

    return Scaffold(
      backgroundColor: p.ground,
      body: Container(
        decoration: BoxDecoration(
          // The chrome is one step above the drawing ground, not the same
          // black: the sheet is the deepest level on the screen, and a header
          // that is the same black as the sheet has no edge.
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [MColors.surfaceDeep, MColors.surfaceDeepAlt],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _topBar(),
              _toolRow(),
              const SizedBox(height: 5),
              _layerRow(),
              _snapRow(),
              Expanded(
                child: _showMembers
                    ? Column(
                        children: [
                          Expanded(child: _sheet()),
                          if (_show3d)
                            SizedBox(height: 168, child: _preview3d()),
                          SizedBox(
                            height: 172,
                            child: PlanMembersPanel(
                              doc: _doc,
                              selectedId: _selectedId,
                              onSelect: (id) =>
                                  setState(() => _selectedId = id),
                              onLength: _setLength,
                              onSize: _setColumnSize,
                              outlineAreaM2: _floorArea(),
                              level: _level,
                            ),
                          ),
                        ],
                      )
                    : _show3d
                    ? Column(
                        children: [
                          Expanded(flex: 3, child: _sheet()),
                          Expanded(flex: 2, child: _preview3d()),
                        ],
                      )
                    : _sheet(),
              ),
              _statusBar(drawing),
            ],
          ),
        ),
      ),
    );
  }

  /// The building the drawing makes, for the preview beside it.
  ///
  /// The spans come from the drawn columns when they are a grid, because that is
  /// the grid the engines would compute from; when they are not, the bays stay
  /// the project's and the caption says so, rather than the preview quietly
  /// drawing a different building. Everything the sheet does not carry - the
  /// loads, the thicknesses, the footings, the stair - is the project's own.
  BuildingModel _previewModel() {
    final app = AppState.instance.model;
    final g = DrawnGrid.of(_doc);
    final grid = g != null && g.isComplete ? g : null;
    final storeyH = app.storeyHeightM;
    // The floor is the shape he closed, not the project's rectangle: the walls
    // he drew enclose a plan, and the 3D stands on that plan. Without it the
    // drawing was in the picture as lines and the slab under it was the
    // project's, so an L stood on a rectangle.
    final outline = drawnOutline(_doc);
    final spans = outline == null ? null : drawnSpans(_doc, outline);
    final held = <String, double>{
      for (final w in app.walls ?? const <WallNode>[]) w.id: w.heightM,
    };
    return BuildingModel(
      xSpans: spans != null
          ? [
              for (var i = 1; i < spans.xs.length; i++)
                spans.xs[i] - spans.xs[i - 1],
            ]
          : grid?.xSpans ?? app.xSpans,
      ySpans: spans != null
          ? [
              for (var i = 1; i < spans.ys.length; i++)
                spans.ys[i] - spans.ys[i - 1],
            ]
          : grid?.ySpans ?? app.ySpans,
      site: outline != null
          ? SiteModel(outline: [for (final p in outline) SitePoint(p.dx, p.dy)])
          : app.site,
      loads: AppState.instance.loads,
      floors: app.floors,
      storeyHeightM: storeyH,
      columnSideM: app.columnSideM,
      beamWidthM: app.beamWidthM,
      slabThicknessM: app.slabThicknessM,
      footings: app.footings,
      drawnColumns: app.drawnColumns,
      drawnBeams: app.drawnBeams,
      // The building's walls, not only this sheet's: the project's own placed
      // walls are in the picture on their storeys, and a wall he is drawing now
      // is in it before the row is written. The sheet's run is the fresher of
      // the two - it is what he is looking at - so it wins where both exist, and
      // the export and the picture read the same walls.
      walls: [
        for (final w in app.walls ?? const <WallNode>[])
          if (!_doc.walls.any((r) => r.storeId == w.id)) w,
        for (final r in _doc.walls)
          WallNode(
            id: r.storeId ?? r.id,
            x0: r.a.dx,
            y0: r.a.dy,
            x1: r.b.dx,
            y1: r.b.dy,
            thicknessM: r.thicknessM,
            heightM: (r.storeId != null ? held[r.storeId] : null) ?? storeyH,
            floor: r.level,
          ),
      ],
      openings: [
        ...app.openings,
        for (final o in _doc.openings)
          [
            SitePoint(o.a.dx, o.a.dy),
            SitePoint(o.b.dx, o.a.dy),
            SitePoint(o.b.dx, o.b.dy),
            SitePoint(o.a.dx, o.b.dy),
          ],
      ],
    );
  }

  /// Turns the camera to the side the walls are on.
  ///
  /// The preview opens on the building, and at the isometric default a wall on
  /// the far edge stands behind the slab: the picture reads as a plate on legs,
  /// and the wall he drew is a sliver of its top. So the camera starts on the
  /// side the walls face - the mean outward normal of the walls on this sheet -
  /// and a drawing with no walls keeps the angle it had.
  void _aimAtTheWalls() {
    final walls = _doc.walls;
    if (walls.isEmpty) return;
    var cx = 0.0, cy = 0.0;
    for (final w in walls) {
      cx += (w.a.dx + w.b.dx) / 2;
      cy += (w.a.dy + w.b.dy) / 2;
    }
    cx /= walls.length;
    cy /= walls.length;
    var nx = 0.0, ny = 0.0;
    for (final w in walls) {
      final dx = w.b.dx - w.a.dx;
      final dy = w.b.dy - w.a.dy;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-9) continue;
      // The normal to the run, turned to point away from the middle of the
      // walls: the outside of the room they close.
      var ux = -dy / len, uy = dx / len;
      final mx = (w.a.dx + w.b.dx) / 2 - cx;
      final my = (w.a.dy + w.b.dy) / 2 - cy;
      if (ux * mx + uy * my < 0) {
        ux = -ux;
        uy = -uy;
      }
      nx += ux;
      ny += uy;
    }
    if (nx.abs() < 1e-9 && ny.abs() < 1e-9) return;
    // The painter's camera sits at theta = pi/4 - yaw, so this is the yaw that
    // puts the eye on the side the walls face.
    final theta = math.atan2(ny, nx);
    setState(() => _camYaw = math.pi / 4 - theta);
  }

  /// The 3D of the drawing, on the sheet beside it.
  Widget _preview3d() {
    final p = SheetPalette.cad;
    final g = DrawnGrid.of(_doc);
    final isGrid = g != null && g.isComplete;
    final outlined = drawnOutline(_doc) != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border.all(color: p.fill.withValues(alpha: 0.22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            // Its own boundary: the preview repaints on every edit, and a test
            // can look at the building alone without the sheet around it.
            child: RepaintBoundary(
              key: const ValueKey('plan-preview-3d'),
              // The picture is drawn inside its own box: a plan that fills the
              // frame made the building reach past it and run under the caption
              // below, so the words sat on the roof.
              child: ClipRect(
                child: Listener(
                  onPointerDown: (e) => _press3d = e.localPosition,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    // No double tap here: a tap already picks a member, and a
                    // detector that waits to see whether a tap is the first half
                    // of a double makes every pick late by the double-tap
                    // timeout. The way home is a button, below.
                    onTapUp: (d) => _pick3d(d.globalPosition),
                    onScaleStart: _scaleStart3d,
                    onScaleEnd: _scaleEnd3d,
                    onScaleUpdate: (d) => setState(() {
                      if (_moving3d) {
                        // The finger is on a member: it moves the member, by the
                        // plan distance under it, snapped like every other move.
                        final at = _planUnder(d.focalPoint);
                        if (at != null) _dragTo(at);
                        return;
                      }
                      // One finger turns the building; two fingers zoom it and
                      // move it under them. The drawing is not touched: turning
                      // the camera is not editing the plan.
                      if (d.pointerCount >= 2) {
                        _camZoom = (_camZoomAtStart * d.scale).clamp(0.4, 3.0);
                        // The pan is clamped to the frame: a building dragged
                        // off its own preview is a picture of nothing, and the
                        // way back is not obvious.
                        _camPan = Offset(
                          (_camPan.dx + d.focalPointDelta.dx).clamp(
                            -400.0,
                            400.0,
                          ),
                          (_camPan.dy + d.focalPointDelta.dy).clamp(
                            -400.0,
                            400.0,
                          ),
                        );
                        return;
                      }
                      final step = d.focalPointDelta;
                      _camYaw += step.dx * 0.008;
                      _camPitch = (_camPitch + step.dy * 0.10).clamp(4.0, 88.0);
                    }),
                    child: Stack(
                      children: [
                        Listener(
                          onPointerSignal: (e) {
                            if (e is PointerScrollEvent) {
                              setState(() {
                                _camZoom =
                                    (_camZoom * (1 - e.scrollDelta.dy / 600))
                                        .clamp(0.4, 3.0);
                              });
                            }
                          },
                          child: Building3D(
                            key: _preview3dKey,
                            model: _previewModel(),
                            onlyFloor: AppState.instance.model.floors > 1
                                ? _level
                                : null,
                            yaw: _camYaw,
                            pitch: _camPitch,
                            zoom: _camZoom,
                            pan: _camPan,
                            selected: _selectedBox(),
                            ground: p.ground,
                            soft: p.muted,
                            ink: p.ink,
                            labelStyle: _manrope(const TextStyle()),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          top: 6,
                          child: IgnorePointer(child: _massChip(p)),
                        ),
                        // A camera that can be moved needs a way home: one tap
                        // puts the building back in the frame, facing the walls,
                        // at the zoom it opened with.
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: _IconAction(
                            icon: Icons.center_focus_strong_outlined,
                            tooltip: tr('Reset the view'),
                            onTap: () => setState(() {
                              _camPan = Offset.zero;
                              _camZoom = 1;
                              _aimAtTheWalls();
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
            child: Text(
              outlined
                  ? tr(
                      'The drawing, as it stands: the floor is the shape your walls close, and every column, beam and hole on this sheet is in it',
                    )
                  : isGrid
                  ? tr(
                      'The drawing, as it stands: every wall, column, beam and hole on this sheet',
                    )
                  : tr(
                      'The bays are the project\'s: these columns are not a grid, so the drawing sets the walls and not the bays',
                    ),
              maxLines: 2,
              // A caption under the picture is read, not measured: the sheet's
              // reading size, not the drawing's.
              style: MTypeSheet.forPalette(p).unit
                  .copyWith(color: isGrid ? p.muted : MColors.review),
            ),
          ),
        ],
      ),
    );
  }

  /// What the picture is, written on the picture. The mass is the floor the
  /// walls close and the walls standing on it, seen as one closed body: a
  /// reader who takes it for the plan's own walls would think the model has
  /// walls his drawing does not.
  Widget _massChip(SheetPalette p) => Container(
    padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(MRadiusDrawing.mark),
      color: p.ground.withValues(alpha: 0.82),
      border: Border.all(color: p.fill.withValues(alpha: 0.14)),
    ),
    child: Text(
      tr("THE BUILDING'S WALLS · project and sheet"),
      maxLines: 2,
      // The one thing on the picture that is a sentence rather than a number:
      // it says what the picture contains, so it is read for meaning and takes
      // the reading size. The rule in tokens.dart allows small text only for a
      // dimension, and this is not a dimension.
      style: MTypeSheet.forPalette(p).unit.copyWith(color: p.muted),
    ),
  );

  Widget _topBar() {
    final p = SheetPalette.cad;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_ios_new, size: 15, color: p.muted),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: tr('Back'),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The bar sits on the sheet, and the sheet is black whatever
                // theme the rest of the app is in. Its type comes from the
                // sheet's palette for that reason: read from the app's, a light
                // theme draws the title in the page's ink on a black bar, which
                // is a title nobody can see.
                Text(
                  tr('Plan'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _manrope(
                    MTypeSheet.forPalette(p).screen.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: 2),
                // A sheet about precision cannot open with a cut-off word: the
                // line shrinks to the room the bar has instead of losing its
                // last letters.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    tr('DRAWING SHEET'),
                    maxLines: 1,
                    style: _manrope(
                      MTypeSheet.forPalette(p).eyebrow.copyWith(color: p.muted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _IconAction(
            icon: Icons.undo,
            tooltip: tr('Undo'),
            onTap: _history.canUndo ? _undo : null,
          ),
          _IconAction(
            icon: Icons.redo,
            tooltip: tr('Redo'),
            onTap: _history.canRedo ? _redo : null,
          ),
          _IconAction(
            icon: Icons.view_list_outlined,
            tooltip: tr('Members'),
            onTap: () => setState(() => _showMembers = !_showMembers),
          ),
          // The sheet goes out as a drawing: the plan itself, in millimetres,
          // with the walls at their thickness and the dimensions on it. It is
          // the same button the member screens carry, so a drawing leaves the
          // app the same way from every screen.
          // The button is the app's own, so a drawing leaves from every screen
          // the same way; the frame around it is this bar's, because a bare
          // icon beside three framed ones reads as a disabled control.
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MRadius.sm),
              border: Border.all(
                color: SheetPalette.cad.fill.withValues(alpha: 0.18),
              ),
            ),
            child: ExportDxfButton(
              member: 'Plan',
              project: AppState.instance.projectName,
              build: (name, isDemo) async => dxfBytes(
                PlanDxf(
                  doc: _doc,
                  projectName: name,
                  level: _level,
                  revision: 'A',
                  date: DateTime.now(),
                  isDemo: isDemo,
                  gridStepM: _snap.gridStepM,
                ).build(),
              ),
            ),
          ),
          _IconAction(
            icon: Icons.view_in_ar_outlined,
            tooltip: tr('3D'),
            onTap: () => setState(() {
              if (!_show3d) _aimAtTheWalls();
              _show3d = !_show3d;
            }),
          ),
        ],
      ),
    );
  }

  /// The storeys: one chip per floor of the project, and the sheet shows the
  /// one that is lit. A drawing of a building is a drawing of one storey at a
  /// time; without this strip the sheet was a plan of no floor in particular.
  int get _floors => AppState.instance.model.floors.clamp(1, 60);

  Widget _levelStrip(SheetPalette p) {
    final floors = _floors;
    // One storey is not a choice: the strip would offer the only floor there
    // is.
    if (floors <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < floors; i++)
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() {
                _level = i;
                _selectedId = null;
                _anchor = null;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  color: i == _level
                      ? MColors.review
                      : p.fill.withValues(alpha: 0.05),
                  border: Border.all(
                    color: i == _level
                        ? MColors.review
                        : p.fill.withValues(alpha: 0.14),
                  ),
                ),
                child: Text(
                  'L${i + 1}',
                  style: MTypeSheet.forPalette(p).eyebrow.copyWith(
                    letterSpacing: planTracking(0.4),
                    fontWeight: FontWeight.w800,
                    color: i == _level ? MColors.surfaceDeep : p.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// The layers: a tap with something selected moves it there, a tap with
  /// nothing selected shows or hides the layer, and a long press locks it.
  Widget _layerRow() {
    final p = SheetPalette.cad;
    final sel = _selectedId;
    final selectedLayer = sel == null
        ? null
        : _doc.runById(sel)?.layer ??
              _doc.columns.where((c) => c.id == sel).firstOrNull?.layer;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // The storeys come first, in the row that has room: the sheet is a
          // drawing of one floor, and the header had no width left for them on
          // a narrow phone. A one-storey project has no floor to choose, so it
          // shows nothing here.
          _levelStrip(p),
          if (_floors > 1)
            Padding(
              padding: const EdgeInsets.only(right: 6, left: 2),
              child: Container(
                width: 1,
                height: 16,
                color: p.fill.withValues(alpha: 0.14),
              ),
            ),
          // Picking several members, and how many are picked: a mode with no
          // count is a mode the user has to guess at.
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _togglePickMany,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  color: _pickMany
                      ? MColors.review.withValues(alpha: 0.16)
                      : p.fill.withValues(alpha: 0.06),
                  border: Border.all(
                    color: _pickMany
                        ? MColors.review
                        : p.fill.withValues(alpha: 0.16),
                  ),
                ),
                child: Text(
                  _picked.isEmpty
                      ? tr('PICK')
                      : trf('PICK {0}', ['${_picked.length}']),
                  style: MTypeSheet.forPalette(p).eyebrow.copyWith(
                    letterSpacing: planTracking(0.4),
                    fontWeight: FontWeight.w800,
                    color: _pickMany ? MColors.review : p.muted,
                  ),
                ),
              ),
            ),
          ),
          for (final l in PlanLayer.values)
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: GestureDetector(
                onLongPress: () => setState(() {
                  if (!_locked.remove(l)) _locked.add(l);
                }),
                child: InkWell(
                  onTap: () {
                    if (sel != null) {
                      _moveToLayer(sel, l);
                      return;
                    }
                    setState(() {
                      if (!_hidden.remove(l)) _hidden.add(l);
                    });
                  },
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(MRadius.sm),
                      border: Border.all(
                        color: selectedLayer == l
                            ? p.brand
                            : p.fill.withValues(alpha: 0.16),
                        width: selectedLayer == l ? 1.2 : 1,
                      ),
                      color: _hidden.contains(l)
                          ? p.fill.withValues(alpha: 0.03)
                          : p.fill.withValues(alpha: 0.06),
                    ),
                    child: Row(
                      children: [
                        if (_locked.contains(l)) ...[
                          Icon(Icons.lock_outline, size: 9, color: p.review),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          tr(l.label),
                          style: _manrope(
                            TextStyle(
                              fontSize: MTypeDrawing.micro,
                              letterSpacing: planTracking(0.9),
                              fontWeight: FontWeight.w800,
                              color: _hidden.contains(l)
                                  ? p.mutedDeep
                                  : p.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Moves what is selected to a layer, in the drawing and in the project's own
  /// row: a wall moved to another layer that only moves on the screen is a wall
  /// that is back on the old layer the next time the drawing is opened.
  void _moveToLayer(String id, PlanLayer layer) {
    if (_locked.contains(layer)) {
      setState(() => _note = tr('that layer is locked'));
      return;
    }
    final run = _doc.runById(id);
    if (run == null) {
      setState(() => _note = tr('a column or a hole stays on its own layer'));
      return;
    }
    final crossing =
        (run.layer == PlanLayer.beams) != (layer == PlanLayer.beams);
    if (crossing && run.storeId != null) {
      // The row belongs to the kind it was written as. Changing the kind makes
      // a different member, so the old row goes and the new one is written with
      // the name the other list gives it - never a wall's steel on a beam.
      if (run.isBeam) {
        deleteBeamRow(run.storeId!);
      } else {
        final refusal = deleteWallRow(run.storeId!);
        if (refusal != null) {
          setState(() => _note = refusal);
          return;
        }
      }
    }
    _commit(_doc.withLayer(id, layer));
    _syncRun(id);
    setState(() => _note = trf('moved to {0}', [tr(layer.label)]));
  }

  Widget _toolRow() {
    final p = SheetPalette.cad;
    Widget tool(PlanTool t, IconData icon, String label) {
      final on = _tool == t;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: InkWell(
            onTap: () => _chooseTool(t),
            borderRadius: BorderRadius.circular(MRadius.inside(MRadius.sm, 2)),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  MRadius.inside(MRadius.sm, 2),
                ),
                color: on
                    ? MColors.selection.withValues(alpha: 0.16)
                    : p.fill.withValues(alpha: 0.035),
                border: Border.all(
                  color: on
                      ? MColors.selection
                      : p.fill.withValues(alpha: 0.10),
                  width: on ? 1.4 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: on ? MColors.selection : p.muted),
                  const SizedBox(height: 2),
                  Text(
                    tr(label),
                    maxLines: 1,
                    style: _manrope(
                      TextStyle(
                        fontSize: MTypeDrawing.note,
                        letterSpacing: planTracking(0.8),
                        fontWeight: FontWeight.w700,
                        color: on ? MColors.selection : p.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
      child: Row(
        children: [
          tool(PlanTool.select, Icons.near_me_outlined, 'SELECT'),
          tool(PlanTool.wall, Icons.horizontal_rule, 'WALL'),
          tool(PlanTool.beam, Icons.more_horiz, 'BEAM'),
          tool(PlanTool.column, Icons.crop_square, 'COLUMN'),
          tool(PlanTool.opening, Icons.highlight_alt, 'HOLE'),
          tool(PlanTool.erase, Icons.backspace_outlined, 'ERASE'),
        ],
      ),
    );
  }

  Widget _snapRow() {
    Widget chip(
      String label, {
      bool on = false,
      VoidCallback? onTap,
      bool strong = false,
    }) => Padding(
      padding: const EdgeInsets.only(right: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MRadius.sm),
            color: on
                ? MColors.selection.withValues(alpha: 0.14)
                : Colors.transparent,
            border: Border.all(
              color: on
                  ? MColors.selection.withValues(alpha: 0.8)
                  : SheetPalette.cad.fill.withValues(alpha: 0.14),
            ),
          ),
          child: Text(
            tr(label),
            style: _manrope(
              TextStyle(
                fontSize: MTypeDrawing.note,
                letterSpacing: planTracking(0.9),
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: on ? MColors.selection : SheetPalette.cad.mutedDeep,
              ),
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(
              'GRID',
              on: _snap.grid,
              onTap: () => setState(() {
                _snap = _snap.copyWith(grid: !_snap.grid);
              }),
            ),
            chip(
              dimTextOfMetres(_snap.gridStepM),
              on: _snap.grid,
              onTap: () => setState(() {
                final i = _gridSteps.indexOf(_snap.gridStepM);
                final next =
                    _gridSteps[(i < 0 ? 0 : i + 1) % _gridSteps.length];
                _snap = _snap.copyWith(gridStepM: next, grid: true);
              }),
            ),
            chip(
              'END',
              on: _snap.endpoint,
              onTap: () => setState(() {
                _snap = _snap.copyWith(endpoint: !_snap.endpoint);
              }),
            ),
            chip(
              'MID',
              on: _snap.midpoint,
              onTap: () => setState(() {
                _snap = _snap.copyWith(midpoint: !_snap.midpoint);
              }),
            ),
            chip(
              'PERP',
              on: _snap.perpendicular,
              onTap: () => setState(() {
                _snap = _snap.copyWith(perpendicular: !_snap.perpendicular);
              }),
            ),
            chip(
              'ORTHO',
              on: _snap.ortho,
              onTap: () => setState(() {
                _snap = _snap.copyWith(ortho: !_snap.ortho);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheet() {
    final p = SheetPalette.cad;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MRadius.md),
                color: p.fill.withValues(alpha: 0.035),
                border: Border.all(color: p.fill.withValues(alpha: 0.10)),
              ),
              clipBehavior: Clip.antiAlias,
              child: PlanCanvas(
                doc: _sheetDoc,
                slab: _slabOutline(),
                tool: _tool,
                hidden: _hidden,
                viewport: _viewport,
                settings: _snap,
                anchor: _anchor,
                cursor: _cursorRaw,
                snap: _snapHit,
                selectedId: _selectedId,
                picked: _picked,
                pickMany: _pickMany,
                wallThicknessM: _wallThicknessM,
                columnSizeM: _columnSizeM,
                onViewport: _onViewport,
                onCursor: _onCursor,
                onPlace: _onPlace,
                onSize: _onSize,
                onDragBegin: _dragBegin,
                onDragTo: _dragTo,
                onDragEnd: _dragEnd,
                onHandleBegin: _handleBegin,
                onHandleTo: _handleTo,
                onHandleEnd: _handleEnd,
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: Column(
              children: [
                _ZoomButton(
                  icon: Icons.add,
                  onTap: () => _zoom(1.35),
                  tooltip: tr('Zoom in'),
                ),
                const SizedBox(height: 5),
                _ZoomButton(
                  icon: Icons.remove,
                  onTap: () => _zoom(1 / 1.35),
                  tooltip: tr('Zoom out'),
                ),
                const SizedBox(height: 5),
                _ZoomButton(
                  icon: Icons.fullscreen,
                  onTap: _fit,
                  tooltip: tr('Fit'),
                ),
              ],
            ),
          ),
          if (_doc.isEmpty && _anchor == null)
            Positioned(
              left: 12,
              top: 12,
              right: 56,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      MRadius.inside(MRadius.md, 5),
                    ),
                    color: SheetPalette.cad.ground.withValues(alpha: 0.75),
                    border: Border.all(
                      color: SheetPalette.cad.fill.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Text(
                    tr(
                      'Tap once for the start of a wall and once for its end. A column is one tap. The grid, the wall ends and the right angle catch the point for you.',
                    ),
                    style: MTypeSheet.of(context).meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 9,
                      height: 1.45,
                      letterSpacing: planTracking(0.2),
                      color: SheetPalette.cad.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusBar(bool drawing) {
    final p = SheetPalette.cad;
    final snap = _snapHit;
    final anchor = _anchor;
    final cursor = snap?.point ?? _cursorRaw;

    final String sizeWord = switch (_tool) {
      // The same unit as the dimensions on the sheet: a chip that says 25 cm
      // beside a dimension that says 250 is two spellings of one thickness.
      PlanTool.wall => dimTextOfMetres(_wallThicknessM),
      PlanTool.beam => dimTextOfMetres(_beamWidthM),
      PlanTool.column => dimTextOfMetres(_columnSizeM),
      _ => '',
    };

    void cycleSize() {
      setState(() {
        if (_tool == PlanTool.wall) {
          final i = _wallSteps.indexOf(_wallThicknessM);
          _wallThicknessM = _wallSteps[(i < 0 ? 0 : i + 1) % _wallSteps.length];
        } else if (_tool == PlanTool.beam) {
          final i = _wallSteps.indexOf(_beamWidthM);
          _beamWidthM = _wallSteps[(i < 0 ? 0 : i + 1) % _wallSteps.length];
        } else if (_tool == PlanTool.column) {
          final i = _columnSteps.indexOf(_columnSizeM);
          _columnSizeM =
              _columnSteps[(i < 0 ? 0 : i + 1) % _columnSteps.length];
        }
      });
    }

    final hint =
        _note ??
        (drawing
            ? tr('Next point, or DONE to end the wall.')
            : switch (_tool) {
                PlanTool.wall => tr('Two taps draw a wall.'),
                PlanTool.beam => tr(
                  'Two taps draw a beam: a member the grid cannot place.',
                ),
                PlanTool.opening => tr('Two taps draw a hole in the floor.'),
                PlanTool.column => tr('One tap places a column.'),
                PlanTool.select => tr(
                  'Tap a wall, a beam, a column or a hole to pick it.',
                ),
                PlanTool.erase => tr('Tap what should go.'),
              });

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.fill.withValues(alpha: 0.09))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Readout(
                label: 'X',
                value: cursor == null ? '—' : dimTextOfMetres(cursor.dx),
              ),
              const SizedBox(width: 10),
              _Readout(
                label: 'Y',
                value: cursor == null ? '—' : dimTextOfMetres(cursor.dy),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MRadiusDrawing.mark),
                  // A chip that is on says so with a light ground, and its
                  // words are the screen's deepest ink: a near-white label on a
                  // near-white chip is a selected state nobody can read.
                  color: (snap?.isSnap ?? false)
                      ? MColors.selection
                      : Colors.transparent,
                  border: Border.all(
                    color: (snap?.isSnap ?? false)
                        ? MColors.selection
                        : p.fill.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  snap == null ? tr('FREE') : tr(snap.label),
                  style: _manrope(
                    TextStyle(
                      fontSize: MTypeDrawing.dim,
                      letterSpacing: planTracking(1),
                      fontWeight: FontWeight.w800,
                      color: (snap?.isSnap ?? false)
                          ? MColors.surfaceDeep
                          : p.mutedDeep,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (drawing && anchor != null && cursor != null) ...[
                Text(
                  lengthText(segmentLength(anchor, cursor)),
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
                const SizedBox(width: 3),
                Text(
                  'mm',
                  style: MTypeSheet.of(context).unit.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${angleText(segmentAngleDeg(anchor, cursor))}°',
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 13,
                    color: MColors.selection,
                  ),
                ),
              ] else if (_tool == PlanTool.select && _selectedId != null) ...[
                // Six actions beside two readouts and a snap chip do not fit a
                // 336 px row: the row overflowed by 22 px and the last buttons
                // were drawn off the edge, where nothing can be tapped. The
                // group scrolls inside the space the row has left, so every
                // action stays reachable on a narrow phone.
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _IconAction(
                            icon: Icons.keyboard_arrow_left,
                            tooltip: tr('Move 0.25 m left'),
                            onTap: () => _moveSelection(const Offset(-0.25, 0)),
                          ),
                          _IconAction(
                            icon: Icons.keyboard_arrow_right,
                            tooltip: tr('Move 0.25 m right'),
                            onTap: () => _moveSelection(const Offset(0.25, 0)),
                          ),
                          _IconAction(
                            icon: Icons.keyboard_arrow_down,
                            tooltip: tr('Move 0.25 m down'),
                            onTap: () => _moveSelection(const Offset(0, -0.25)),
                          ),
                          _IconAction(
                            icon: Icons.keyboard_arrow_up,
                            tooltip: tr('Move 0.25 m up'),
                            onTap: () => _moveSelection(const Offset(0, 0.25)),
                          ),
                          const SizedBox(width: 4),
                          _IconAction(
                            icon: Icons.copy_all_outlined,
                            tooltip: tr('Copy'),
                            onTap: _copySelection,
                          ),
                          _IconAction(
                            icon: Icons.rotate_90_degrees_cw_outlined,
                            tooltip: tr('Rotate 90°'),
                            onTap: _rotateSelection,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else if (sizeWord.isNotEmpty)
                InkWell(
                  onTap: cycleSize,
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(MRadius.sm),
                      border: Border.all(color: p.fill.withValues(alpha: 0.14)),
                    ),
                    child: Text(
                      '${switch (_tool) {
                        PlanTool.wall => tr('WALL'),
                        PlanTool.beam => tr('BEAM'),
                        _ => tr('COLUMN'),
                      }} $sizeWord',
                      style: _manrope(
                        TextStyle(
                          fontSize: MTypeDrawing.note,
                          letterSpacing: planTracking(0.8),
                          fontWeight: FontWeight.w700,
                          color: p.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  hint,
                  maxLines: 2,
                  // The hint is a sentence ("Two taps draw a wall"), so it is
                  // set at the reading size: at 8.5 the Arabic read as a smear
                  // under the row above it, and this guard is what found it.
                  style: MTypeSheet.of(context).unit.copyWith(
                    letterSpacing: planTracking(0.3),
                    color: _note == null ? p.mutedDeep : p.review,
                  ),
                ),
              ),
              if (_noteAction != null) ...[
                const SizedBox(width: 8),
                _NoteAction(label: _noteActionLabel ?? '', onTap: _noteAction),
              ],
              if (drawing) ...[
                const SizedBox(width: 8),
                _Pill(
                  label: tr('DONE'),
                  onTap: () => setState(() => _anchor = null),
                  filled: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          // What this screen does not do, on the screen and not in a report. He
          // opens it and tries it, and a tool that is not there has to say so
          // where he looks for it. Every line here is a capability that was asked
          // for and is not built yet; when one is built its line leaves this list.
          GestureDetector(
            onTap: () => setState(() => _showMissing = !_showMissing),
            child: Text(
              _showMissing
                  ? tr(
                      'ALL DIMENSIONS IN mm · NOT IN THIS BUILD: slabs · stairs · '
                      'chained dimensions · properties · PDF out of this drawing',
                    )
                  : tr(
                      'ALL DIMENSIONS IN mm · tap for what this screen does not '
                      'do yet',
                    ),
              // A sentence, not a dimension: 7.5 is the size for a number read
              // against the paper, and this line is read for meaning. Measured:
              // the same 9.5 line is 11.0 px in Latin and 13.0 px in Arabic, so
              // at 7.5 the Arabic was both too small and set in a box measured
              // for Latin.
              maxLines: 2,
              style: MTypeSheet.of(context).unit.copyWith(
                letterSpacing: planTracking(0.2),
                color: p.review.withValues(alpha: 0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: _manrope(
            TextStyle(
              fontSize: MTypeDrawing.note,
              letterSpacing: planTracking(1),
              fontWeight: FontWeight.w700,
              color: SheetPalette.cad.mutedDeep,
            ),
          ),
        ),
        const SizedBox(width: 3),
        SizedBox(
          width: 38,
          child: Text(
            value,
            maxLines: 1,
            style: MTypeSheet.of(context).value.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 12,
              color: SheetPalette.cad.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

/// The control a note carries when the note would otherwise be a dead end.
/// Drawn in the sheet's own warning ink, because it is the one thing on the
/// screen he is meant to press.
class _NoteAction extends StatelessWidget {
  const _NoteAction({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MRadius.sm),
          color: MColors.review.withValues(alpha: 0.12),
          border: Border.all(color: MColors.review.withValues(alpha: 0.55)),
        ),
        child: Text(
          label,
          style: MTypeSheet.forPalette(SheetPalette.cad).eyebrow.copyWith(
            letterSpacing: planTracking(0.6),
            fontWeight: FontWeight.w800,
            color: MColors.review,
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.onTap, this.filled = false});
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MRadius.sm),
          color: filled ? MColors.selection : Colors.transparent,
          border: Border.all(
            color: filled
                ? MColors.selection
                : SheetPalette.cad.fill.withValues(alpha: 0.16),
          ),
        ),
        child: Text(
          label,
          style: MTypeSheet.forPalette(SheetPalette.cad).eyebrow.copyWith(
            letterSpacing: planTracking(1.1),
            fontWeight: FontWeight.w800,
            // The filled state is the app's near-white chip: its words are the
            // screen's deepest ink, because white on white is a control with no
            // label, which is the one state a man has to be able to read.
            color: filled ? MColors.surfaceDeep : SheetPalette.cad.muted,
          ),
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.tooltip, this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MRadius.sm),
        child: Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MRadius.sm),
            border: Border.all(
              color: SheetPalette.cad.fill.withValues(alpha: on ? 0.18 : 0.07),
            ),
          ),
          child: Icon(
            icon,
            size: 15,
            color: on
                ? SheetPalette.cad.inkSoft
                : SheetPalette.cad.mutedDeep.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MRadius.sm),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MRadius.sm),
            color: SheetPalette.cad.ground.withValues(alpha: 0.8),
            border: Border.all(
              color: SheetPalette.cad.fill.withValues(alpha: 0.14),
            ),
          ),
          child: Icon(icon, size: 15, color: SheetPalette.cad.inkSoft),
        ),
      ),
    );
  }
}
