import 'dart:math' as math;

// dart:core is imported under a prefix because the design tokens declare their
// own `Type`, and the gesture map is keyed by the core one.
import 'dart:core';
import 'dart:core' as core;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'footing_engine.dart';
import 'building_model.dart';
import 'model_footings.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'design/building_3d.dart';
import 'design/column_sections.dart';
import 'design/tokens.dart';
import 'design/system/tokens.dart';
import 'design/sheet_body_scaffold.dart';
import 'app_state.dart';
import 'l10n.dart';
import 'report/report_action.dart';
import 'report/set_from_model.dart';
import 'schedule_engine.dart';
import 'wall_engine.dart';
import 'punching_screen.dart';
import 'walls_store.dart';
import 'beam_loads.dart';

/// The building, in the app, in his hands.
///
/// Drag to turn it, pinch to zoom, and a section plane he can move with one
/// finger, so he can walk round the building and look inside it instead of
/// looking at a picture of it. The columns carry the verdict the column design
/// gave them: a column that failed says so in the model, with its number on it,
/// so a failure is found by looking at the building.
class BuildingScreen extends StatelessWidget {
  const BuildingScreen({super.key, this.model});
  final BuildingModel? model;

  @override
  Widget build(BuildContext context) => SheetBodyScaffold(
    title: tr('The building in 3D'),
    subtitle: tr('BUILDING / THE MODEL IN THREE DIMENSIONS'),
    // The model is drawn, not graded: the bar carries no verdict.
    actions: [_SetReportButton(model: model)],
    // The model is read from the project on every call, so a wall drawn on the
    // plan sheet is in it the moment its row is written. This screen did not
    // listen for that: it built once and showed the building as it stood when
    // it was opened, so an edit made elsewhere needed a trip out and back to be
    // seen. It listens to the project's own revision now, and a change on any
    // screen is this screen's change.
    body: ValueListenableBuilder<int>(
      valueListenable: AppState.instance.valueRevision,
      builder: (context, _, __) => BuildingModelView(model: model),
    ),
  );
}

/// One tap and the whole floor is a document: a cover, then a sheet for every
/// panel, every column group and every beam line the model holds.
class _SetReportButton extends StatefulWidget {
  const _SetReportButton({this.model});
  final BuildingModel? model;

  @override
  State<_SetReportButton> createState() => _SetReportButtonState();
}

class _SetReportButtonState extends State<_SetReportButton> {
  bool _making = false;

  /// The inputs where the screen has moved on since the designs were built.
  /// It compares what the screens hold now with what the designs were made
  /// with, and says both rather than choosing one.
  List<String> _movedSince(BuildingModel model) {
    final covers = coverInputsFromAppState();
    final out = <String>[];
    // The project's own soil and grades, the same config every other footing
    // path takes: this line carried a literal 250 kPa and a 30/400 fallback.
    final footings = footingsForModel(
      covers: coverInputsFromAppState(),
      model,
      config: footingsConfigFromAppState(),
      lateralCases: AppState.instance.lateralCasesForFrame,
    ).config;
    if (covers.footingMm != footings.coverMm) {
      out.add(
        'Footing cover: the designs used ${footings.coverMm.toStringAsFixed(0)} mm, the '
        'screen holds ${covers.footingMm.toStringAsFixed(0)} mm. The footing sheets were built '
        'with the first.',
      );
    }
    // The design load is the loads' own result now, so the only thing left to
    // say is when there is none: a building drawn on a load nobody entered.
    final wu = model.designLoadKnm2;
    if (wu == null) {
      out.add(
        'Areal load: ${model.designLoadMissing ?? "the loads are not entered"}, '
        'so the columns and beams below are not designed.',
      );
    }
    return out;
  }

  Future<void> _make() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final project = AppState.instance.projectName;
    try {
      final name = project ?? 'Default model (demo)';
      // The screen's own building: `widget.model` when the caller passed one,
      // and the project's otherwise. The app's default building was what this
      // line printed when the caller passed nothing.
      final model = widget.model ?? AppState.instance.model;
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Design report', name),
        build: () => setForModel(
          model,
          lang: AppState.instance.documentLanguage,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          isDemo: project == null,
          // The project's own walls, designed by the same engine the walls
          // screen uses, so the sheet in the set prints what the screen shows.
          walls: designWalls(
            projectWalls() ?? const [],
            wallConfigFromAppState(),
          ),
          wallConfig: wallConfigFromAppState(),
          covers: coverInputsFromAppState(),
          // What the screens say now against what the designs were built with.
          // A page that printed the screen's value as if it had been used is
          // worse than a page with no inputs at all, so the differences are
          // collected here and printed as their own rows.
          movedOn: _movedSince(model),
          schedule: scheduleForModel(model),
          punching: projectPunching(),
        ).build(),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('PDF report for the whole floor'),
    icon: _making
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.picture_as_pdf_outlined),
    onPressed: _making ? null : _make,
  );
}

/// The interactive model itself, so the Model screen's 3D tab and a full page
/// are the same view and not two copies of it.
class BuildingModelView extends StatefulWidget {
  const BuildingModelView({super.key, this.model});
  final BuildingModel? model;

  @override
  State<BuildingModelView> createState() => _BuildingModelViewState();
}

/// What the footing list contradicts, in the words the screen shows.
List<String> _footingWarnings(BuildingModel m) {
  final pads = m.footings ?? const <FootingNode>[];
  final columns = {for (final c in m.columns) c.id};
  String? columnOf(FootingNode f) {
    if (f.columnId != null && columns.contains(f.columnId)) return f.columnId;
    final n = columnNumberIn(f.id);
    return n != null && columns.contains('C$n') ? 'C$n' : null;
  }

  final unresolved = [
    for (final f in pads)
      if (columnOf(f) == null) f.id,
  ];
  final claims = <String, List<String>>{};
  for (final f in pads) {
    final c = columnOf(f);
    if (c == null) continue;
    claims.putIfAbsent(c, () => []).add(f.id);
  }
  final shared = {
    for (final e in claims.entries)
      if (e.value.length > 1) e.key: e.value,
  };
  return [
    if (unresolved.isNotEmpty)
      '${tr('footings with no column in the model, so they are not drawn')}: '
          '${unresolved.join(', ')}',
    for (final e in shared.entries)
      '${tr('two footings claim column')} ${e.key}: ${e.value.join(', ')}',
  ];
}

class _BuildingModelViewState extends State<BuildingModelView> {
  // The model is read from the project on every build, not captured once: the
  // picture has to be the building the project holds, so a bay he changes is a
  // bay the 3D draws. A model passed in wins, for a sheet that prints another
  // building.
  BuildingModel get _model => widget.model ?? AppState.instance.model;

  String? _cacheKey;
  ColumnConvergence? _cached;

  /// The column design for the model on screen, recomputed when any number it
  /// was made from changes and not on every rebuild.
  /// The model the picture is drawn from: his geometry, plus the sections the
  /// designs gave it. Nothing is added to the model itself - the design is a
  /// result, and a result does not become his input.
  BuildingModel get _drawnModel {
    final m = _model;
    final sections = _designedSections();
    return BuildingModel(
      xSpans: m.xSpans,
      ySpans: m.ySpans,
      loads: m.loads,
      floors: m.floors,
      storeyHeightM: m.storeyHeightM,
      storeyHeights: m.storeyHeights,
      columnSideM: m.columnSideM,
      beamWidthM: m.beamWidthM,
      slabThicknessM: m.slabThicknessM,
      stairI: m.stairI,
      stairJ: m.stairJ,
      walls: m.walls,
      footings: m.footings,
      // The columns the plan placed. This list is rebuilt field by field, and a
      // field left out of it is a column the model has and the picture does not:
      // the 3D showed the same building with and without it, pixel for pixel.
      drawnColumns: m.drawnColumns,
      drawnBeams: m.drawnBeams,
      columnSectionsMm: sections.columns,
      beamWidthMmPerLine: sections.beamWidths,
    );
  }

  ColumnConvergence get _design {
    final m = _model;
    final cover = coverInputsFromAppState();
    final key =
        '${m.xSpans}|${m.ySpans}|${m.floors}|'
        '${m.heightsM.join(",")}|${m.designLoadKnm2}|'
        '${m.columnSideM}|${m.beamWidthM}|${m.slabThicknessM}|'
        '${cover.columnMm}|${cover.fireHours}';
    if (key != _cacheKey || _cached == null) {
      _cacheKey = key;
      // The cover and the fire period are the project's. A config built on the
      // engine's own 25 mm and two hours converges a column for another
      // building, and the picture then agrees with the wrong column.
      _cached = convergeColumns(
        m,
        overrides: AppState.instance.columnOverrides,
        config: ColumnsConfig(
          fcu: materialsFromAppState().fcu,
          fy: materialsFromAppState().fy,
          coverMm: cover.columnMm,
          fireHours: AppState.instance.projectFireHours,
        ),
      );
    }
    return _cached!;
  }

  /// The sections the picture is drawn on, from the designs the screens and the
  /// schedules read. A column whose design gives it one section is drawn on it
  /// on every storey; a column whose design steps with height is left on the
  /// section he entered, because the group the engine numbers is not the storey
  /// order, and a picture that guesses it draws the wrong section on the right
  /// column. The count of those is on screen.
  ({Map<String, (double, double)> columns, Map<String, double> beamWidths})
  _designedSections() {
    final m = _model;
    final key = _cacheKey;
    if (_sectionsKey == key && _sections != null) return _sections!;
    final design = _design.design;
    final columns = columnSectionsMm(m, design);
    _steppedColumns = columnsWithoutDesignedSection(m, design);
    final widths = <String, double>{};
    for (final line in m.beamLines) {
      final lineDesign = designBeamLineWithLoads(m, line);
      if (lineDesign == null) continue;
      final d = lineDesign.design;
      if (d.widthMm > 0) widths[line.name] = d.widthMm;
    }
    final out = (columns: columns, beamWidths: widths);
    _sectionsKey = key;
    _sections = out;
    return out;
  }

  /// How many columns the design steps with height. Those are drawn on the
  /// section he entered, and the screen says so rather than drawing a guess.
  int _steppedColumns = 0;

  String? _sectionsKey;
  ({Map<String, (double, double)> columns, Map<String, double> beamWidths})?
  _sections;

  /// The default view is turned a fifth of a turn anticlockwise, and that is a
  /// decision about what a person has to be able to see rather than a taste in
  /// angles. At zero the balcony leaves the facade edge-on and reads as a sliver
  /// of slab: it is in the frame, it is not occluded, and it still does not read
  /// as a balcony. Turned twenty degrees its length comes toward the viewer, so
  /// the rail runs across the picture instead of pointing at him, and the stair
  /// tower keeps its flights in view. The frame is the model's own bounding box,
  /// so a building with different spans, or a balcony on another facade, is
  /// still fitted whole.
  /// The camera, held apart from the screen's own state. A finger moving is a
  /// new camera value, not a new screen: the engine, the markers and the panels
  /// are rebuilt sixty times a second when the whole screen is setState'd, and
  /// that is what made the turn stutter. Only the canvas listens here.
  final ValueNotifier<_Cam> _cam = ValueNotifier<_Cam>(
    _Cam(
      yaw: -20 * math.pi / 180,
      pitch: Building3DPainter.defaultPitch,
      zoom: 1,
      pan: Offset.zero,
    ),
  );

  double get _yaw => _cam.value.yaw;
  double get _pitch => _cam.value.pitch;
  double get _zoom => _cam.value.zoom;
  Offset get _pan => _cam.value.pan;

  /// The camera's height above the horizon. [Building3DPainter.defaultPitch] is
  /// the height the picture has always been taken from, so a screen that is
  /// never dragged draws exactly what it drew before; the drag moves it from
  /// under the ground to straight down.
  /// One of his walls drawn open for the look, so the room behind it is seen.
  /// The option is only offered when the project holds a wall: a model with
  /// none has nothing to open, and the screen says so by not offering it.
  bool _cutWalls = true;

  double? _cutX;

  /// The height the building is cut at, and the roof switch: the two ways to
  // see a floor that a slab is covering. A wall built on the ground floor is
  // hidden under every slab above it, and telling him to look from the front is
  // not an answer.
  double? _cutZ;
  bool _hideRoof = false;

  /// The floors on the screen, empty for all of them. A set and not one number:
  /// a man comparing two storeys wants the column to be seen reaching from one
  /// into the next, and a single floor on its own cannot show that.
  Set<int> _floors = <int>{};

  /// The part he tapped, and the sentence that names it.
  B3Box? _picked;
  String? _pickedLabel;
  final GlobalKey _canvasKey = GlobalKey();

  // Live pointers on the canvas: one finger turns, two pinch. Tracked here
  // rather than through a gesture arena, because the canvas sits in a list that
  // claims a vertical drag before the camera sees it.
  final Map<int, Offset> _pointers = <int, Offset>{};
  double? _pinchDistance;
  double? _pinchZoom;
  Offset? _pinchCentre;

  /// The ground, as a surface or as a grade line. On by default: a footing is
  /// buried, and a surface is what buries it, so the switch that shows the
  /// footings is the one that takes the ground away - and the grade line stays
  /// so they do not float with nothing to measure against.
  bool _ground = true;

  /// The bottom of the drawing: the deepest footing, and the ground itself when
  /// the project holds no footing. The level slider starts here, so the plane
  /// can be taken under the ground and the footings seen cut, not only above
  /// the datum - which is where the range used to stop.
  double get _lowestM {
    var low = 0.0;
    for (final f in _model.footings ?? const <FootingNode>[]) {
      if (f.depthM > low) low = f.depthM;
    }
    // No footing is the datum itself, and a minus zero on a slider reads as a
    // mistake.
    return low == 0 ? 0 : -low;
  }

  /// The line under the picture: how much of the model the switches are holding
  /// back. The roof coming off and the plane cutting are a look, not a change -
  /// the model keeps every part - and a drawing that is short because of a
  /// switch has to say so, or it reads as a building that lost its parts.
  String? _hiddenLine() {
    final full = buildBuildingBoxes(_drawnModel);
    final shown = buildBuildingBoxes(
      _drawnModel,
      floors: _floors.isEmpty ? null : _floors,
      cutX: _cutX,
      cutZ: _cutZ,
      hideTopSlab: _hideRoof,
      cutWalls: _cutWalls,
    );
    final notDrawn = full.length - shown.length;
    if (notDrawn <= 0) return null;
    final why = <String>[
      if (_hideRoof) tr('roof off'),
      if (_cutZ != null) '${tr('cut at')} ${_cutZ!.toStringAsFixed(1)} m',
      if (_cutX != null) '${tr('section at')} ${_cutX!.toStringAsFixed(1)} m',
      if (_floors.isNotEmpty)
        trf('floor {0}', [
          (_floors.toList()..sort()).map((f) => f + 1).join(', '),
        ]),
    ];
    // "78/150", not "78 of 150": the word between the two numbers would have to
    // be a dictionary key, and a key called 'of' is the next man's collision.
    return '${tr('not drawn')}: $notDrawn/${full.length}'
        '${why.isEmpty ? '' : ' \u00b7 ${why.join(' \u00b7 ')}'}';
  }

  /// One degree short of each pole, where "up" has no direction left.
  static const double _pitchLimit = 89.0;

  void _reset() => setState(() {
    _cam.value = _Cam(
      yaw: -20 * math.pi / 180,
      pitch: Building3DPainter.defaultPitch,
      zoom: 1,
      pan: Offset.zero,
    );
    _ground = true;
    _cutZ = null;
    _hideRoof = false;
    _pointers.clear();
    _pinchDistance = null;
    _pinchZoom = null;
    _pinchCentre = null;
  });

  void _view(double yawDeg, double pitchDeg) => setState(() {
    _cam.value = _cam.value.copyWith(
      yaw: yawDeg * math.pi / 180,
      pitch: pitchDeg,
    );
  });

  /// Where the finger went down, so a tap is told from a turn: a turn that
  /// happens to end on a column is not a tap on that column.
  Offset? _downAt;

  void _pickAt(Offset local) {
    final box = _canvasKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final full = buildBuildingBoxes(_drawnModel);
    final painter = Building3DPainter(
      boxes: buildBuildingBoxes(
        _drawnModel,
        floors: _floors.isEmpty ? null : _floors,
        cutX: _cutX,
        cutZ: _cutZ,
        hideTopSlab: _hideRoof,
        cutWalls: _cutWalls,
      ),
      ink: context.palette.asPalette.textPrimary,
      soft: context.palette.asPalette.textSecondary,
      ground: context.palette.asPalette.background,
      yaw: _yaw,
      pitch: _pitch,
      zoom: _zoom,
      pan: _pan,
      showGround: _ground,
    );
    final hit = painter.pick(local, box.size);
    setState(() {
      _picked = hit;
      _pickedLabel = hit == null ? null : _nameOf(hit, full);
    });
  }

  /// The part named the way a schedule names it: what it is, which one of that
  /// kind it is, its size, and the levels it spans.
  String _nameOf(B3Box b, List<B3Box> full) {
    // By value, not by identity: the part came out of the painter's own list,
    // and the list the name is counted in was built a second time.
    bool same(B3Box o) =>
        o.kind == b.kind &&
        o.x0 == b.x0 &&
        o.x1 == b.x1 &&
        o.y0 == b.y0 &&
        o.y1 == b.y1 &&
        o.z0 == b.z0 &&
        o.z1 == b.z1;
    final n = full.indexWhere(same) + 1;
    String m(double v) => v.toStringAsFixed(2);
    return '${tr(b.kind)} ${n > 0 ? n : '?'} \u00b7 '
        '${m(b.x1 - b.x0)} \u00d7 ${m(b.y1 - b.y0)} \u00d7 ${m(b.z1 - b.z0)} m'
        ' \u00b7 ${m(b.z0)}\u2013${m(b.z1)} m';
  }

  void _cancel(PointerCancelEvent e) {
    _downAt = null;
    _up(e);
  }

  void _down(PointerDownEvent e) {
    _downAt = e.localPosition;
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 2) {
      final p = _pointers.values.toList();
      _pinchDistance = (p[0] - p[1]).distance;
      _pinchZoom = _zoom;
      _pinchCentre = (p[0] + p[1]) / 2;
    }
  }

  void _move(PointerMoveEvent e) {
    final previous = _pointers[e.pointer];
    if (previous == null) return;
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length >= 2) {
      final p = _pointers.values.toList();
      final distance = (p[0] - p[1]).distance;
      final centre = (p[0] + p[1]) / 2;
      if (_pinchDistance != null &&
          _pinchDistance! > 1e-6 &&
          _pinchZoom != null) {
        _cam.value = _cam.value.copyWith(
          zoom: (_pinchZoom! * (distance / _pinchDistance!)).clamp(0.25, 8.0),
        );
      }
      // Two fingers also slide the picture: the midpoint travels with them.
      if (_pinchCentre != null) {
        _cam.value = _cam.value.copyWith(pan: _pan + (centre - _pinchCentre!));
        _pinchCentre = centre;
      }
      return;
    }
    final delta = e.localPosition - previous;
    _cam.value = _cam.value.copyWith(
      yaw: _yaw + delta.dx * 0.008,
      pitch: (_pitch - delta.dy * 0.4).clamp(-_pitchLimit, _pitchLimit),
    );
  }

  void _up(PointerEvent e) {
    // A tap is a finger that went down and came up without travelling: a turn
    // that happens to end over a column is not a tap on that column.
    final downAt = _downAt;
    _downAt = null;
    final tapped = downAt != null && (e.localPosition - downAt).distance < 6;
    if (tapped) _pickAt(e.localPosition);
    _pointers.remove(e.pointer);
    if (_pointers.length < 2) {
      _pinchDistance = null;
      _pinchZoom = null;
      _pinchCentre = null;
    }
  }

  /// A wheel over the model zooms it and does not scroll the page: the page
  /// registers for the same signal, and the resolver lets one registration
  /// through, so registering here is what wins it.
  void _signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final scroll = event as PointerScrollEvent;
      final factor = math.exp(-scroll.scrollDelta.dy / 320);
      _cam.value = _cam.value.copyWith(zoom: (_zoom * factor).clamp(0.25, 8.0));
    });
  }

  @override
  void dispose() {
    _cam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The block takes its colours from the sheet it sits on, not from the
    // Material theme: the two can disagree, and when they did the 3D drew the
    // light palette inside the dark sheet.
    final p = context.palette.asPalette;
    final design = _design.design;
    final markers = _markers(design, p);

    // Two layouts, decided by what the parent offers. In a scrolling page the
    // height is unbounded and the block is sized by its content: the model takes
    // the width it is given at its own aspect and the text and controls follow
    // it, so the block is as tall as the picture needs (inside a fixed 460 px
    // box the picture got 141 x 123 px and the rest was empty ground). Where the
    // height IS bounded the model takes what the controls leave, because there
    // is nowhere to scroll to and a content-sized column would overflow.
    final model = ValueListenableBuilder<_Cam>(
      valueListenable: _cam,
      builder: (context, cam, _) => RepaintBoundary(
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <core.Type, GestureRecognizerFactory>{
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                  (EagerGestureRecognizer instance) {},
                ),
          },
          // The eager recogniser takes the pointer on touch-down, which is what
          // stops the enclosing list from claiming a vertical drag before the camera
          // does; the listener underneath still sees every move, so the camera gets
          // the whole gesture.
          child: Listener(
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _cancel,
            onPointerSignal: _signal,
            child: Building3D(
              key: _canvasKey,
              model: _drawnModel,
              floors: _floors.isEmpty ? null : _floors,
              cutX: _cutX,
              cutZ: _cutZ,
              hideTopSlab: _hideRoof,
              cutWalls: _cutWalls,
              yaw: cam.yaw,
              pitch: cam.pitch,
              zoom: cam.zoom,
              pan: cam.pan,
              showGround: _ground,
              selected: _picked,
              selectionColor: p.warning,
              markers: markers,
              labelStyle: const TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              ),
              ground: p.background,
              soft: p.textSecondary,
              ink: p.textPrimary,
            ),
          ),
        ),
      ),
    );

    final rest = <Widget>[
      // The picture is his geometry and nothing else, and it says so: an earlier
      // view opened a wall and drew a stair through the structure, and the
      // sentence that described it outlived both.
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Text(
          tr(
            _model.hasStair
                ? 'Nothing is removed from the model and nothing is added to '
                      'it: every column, beam and floor you entered is drawn '
                      'where you put it, with the opening in the bay you marked '
                      'for the stair.'
                : 'Nothing is removed from the model and nothing is added to '
                      'it: every column, beam and floor you entered is drawn '
                      'where you put it. No bay is marked for the stair, so no '
                      'opening is drawn.',
          ),
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10.5,
            height: lineHeight(1.4),
            color: p.textSecondary,
          ),
        ),
      ),
      if (_steppedColumns > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Text(
            trf(
              '{0} columns have no designed section for every storey, so the storeys without one are drawn on the section you entered.',
              ['$_steppedColumns'],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.35),
              color: p.textSecondary,
            ),
          ),
        ),
      _controls(p),
    ];

    return ColoredBox(
      color: p.background,
      child: LayoutBuilder(
        builder: (context, box) {
          // The block is one page, and it never grows past the screen it is
          // drawn on. It used to take its height from its content, so every
          // line added under the picture pushed the line that matters off the
          // bottom: at eight floors the block went from 615 to 724 points and
          // "no column fails" sat at 835 on a 691-point page. The picture now
          // takes what the words leave, and the words scroll inside a share of
          // the page instead of pushing it, so eight floors or twenty the line
          // under the picture stays on the screen.
          final limit = box.maxHeight.isFinite
              ? box.maxHeight
              : MediaQuery.sizeOf(context).height - 150;
          return SizedBox(
            height: limit,
            child: Column(
              children: [
                Expanded(child: model),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: limit * 0.72),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: rest,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The columns that failed, in the model, where they stand.
  ///
  /// Only a column that does not pass gets a dot. The column design sizes every
  /// column to carry its own load, so in a converged design the utilisation of
  /// every column lands just under 1.0: in the demo model all twelve sit between
  /// 0.97 and 0.98. A "nearly full" band therefore lit every column, which is
  /// the same as marking nothing, and it put a dot on the far corner outside the
  /// silhouette that read as debris on the page. So the dot means one thing: the
  /// column failed. A building where nothing fails shows nothing to look at, and
  /// the footer says so in words.
  List<B3Marker> _markers(ColumnsDesign design, Palette p) {
    final out = <B3Marker>[];
    for (final node in _model.columns) {
      final rows = design.groups.where((g) => g.code.startsWith(node.id));
      if (rows.isEmpty) continue;
      final worst = rows
          .map((g) => g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil)
          .reduce((a, b) => a > b ? a : b);
      if (worst <= 1.0) continue;
      out.add(
        B3Marker(
          node.xM,
          node.yM,
          _model.heightM,
          node.id,
          p.error,
          failed: true,
        ),
      );
    }
    return out;
  }

  Widget _controls(Palette p) {
    final failed = _markers(_design.design, p).where((m) => m.failed).length;
    final hidden = _hiddenLine();
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.sm,
        Space.lg,
        Space.lg,
      ),
      color: p.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Drag anywhere to turn it in any direction, including from below '
              'and from straight above; pinch or use the wheel to zoom, two '
              'fingers to slide it, and Reset puts the camera back',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: p.textSecondary,
            ),
          ),
          // The two inconsistencies a footing list can carry, in words. A
          // model that contradicts itself must say so: a pad in the wrong place
          // or a footing silently missing is worse than a line he can read.
          for (final w in _footingWarnings(_model))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                w,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.palette.review,
                ),
              ),
            ),
          // The camera, in the same line he reads the model by: the turn, the
          // height it is seen from, and the zoom.
          ValueListenableBuilder<_Cam>(
            valueListenable: _cam,
            builder: (context, cam, _) => Text(
              '${(cam.yaw * 180 / math.pi).toStringAsFixed(0)}° / '
              '${cam.pitch.toStringAsFixed(0)}° · '
              '${cam.zoom.toStringAsFixed(2)}×',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          // The views wrap instead of scrolling sideways. A row that scrolls
          // cut the last chip in half at the right edge on a 360 dp phone, and
          // a control that is half drawn reads as a control that is broken: the
          // word on it was 'Gro'. Wrapping costs a line and shows every chip
          // whole, in either language, without a gesture to find the rest.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _chip(p, tr('Top'), false, () => _view(-20, 89)),
              _chip(p, tr('Front'), false, () => _view(-90, 0)),
              _chip(p, tr('Side'), false, () => _view(0, 0)),
              _chip(p, tr('Under'), false, () => _view(-20, -55)),
              _chip(p, tr('Reset'), false, _reset),
              // The ground switch sits with the views, not in a menu: with
              // the ground on, a footing is under a surface and cannot be
              // seen, and that is the whole reason the switch exists.
              _chip(
                p,
                _ground ? tr('Ground on') : tr('Ground off'),
                !_ground,
                () => setState(() => _ground = !_ground),
              ),
              // The roof comes off in one press. A stack of slabs seen from
              // above hides the floor under it, and the man who just built a
              // wall on that floor is looking at a picture with no wall in it.
              _chip(
                p,
                _hideRoof ? tr('Roof off') : tr('Roof on'),
                _hideRoof,
                () => setState(() => _hideRoof = !_hideRoof),
              ),
              // One of his walls drawn open, so the room behind it is seen.
              // Offered only when he has a wall: a model with none has nothing
              // to open, and a switch that does nothing is worse than no switch.
              if (_drawnModel.walls?.isNotEmpty ?? false)
                _chip(
                  p,
                  _cutWalls ? tr('Wall open') : tr('Wall closed'),
                  _cutWalls,
                  () => setState(() => _cutWalls = !_cutWalls),
                ),
            ],
          ),
          Row(
            children: [
              Text(
                tr('Section'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              Expanded(
                child: Slider(
                  value: _cutX ?? _model.widthM,
                  min: 0,
                  max: _model.widthM,
                  divisions: 40,
                  onChanged: (v) => setState(() {
                    // Past the far edge there is nothing to cut, and that is the
                    // whole building again.
                    _cutX = v >= _model.widthM - 1e-6 ? null : v;
                  }),
                ),
              ),
              Text(
                _cutX == null ? tr('whole') : '${_cutX!.toStringAsFixed(1)} m',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
          Text(
            tr('Cuts across the plan, from one side.'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: p.textSecondary,
            ),
          ),
          Row(
            children: [
              Text(
                tr('Cut at level'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              Expanded(
                child: Slider(
                  value: _cutZ ?? _model.heightM,
                  min: _lowestM,
                  max: _model.heightM,
                  divisions: 40,
                  onChanged: (v) => setState(() {
                    // Above the top there is nothing to cut, and that is the
                    // whole building again.
                    _cutZ = v >= _model.heightM - 1e-6 ? null : v;
                  }),
                ),
              ),
              Text(
                _cutZ == null ? tr('whole') : '${_cutZ!.toStringAsFixed(1)} m',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
          Text(
            tr('Takes everything above this level away.'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: p.textSecondary,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip(
                  p,
                  tr('All floors'),
                  _floors.isEmpty,
                  () => setState(() => _floors = <int>{}),
                ),
                for (var f = 0; f < _model.floors; f++)
                  _chip(
                    p,
                    '${f + 1}',
                    _floors.contains(f),
                    () => setState(() {
                      // Tapping a floor adds it, tapping it again takes it out:
                      // one, two, or every other floor, in any order.
                      if (!_floors.remove(f)) _floors.add(f);
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          if (hidden != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: Text(
                hidden,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.warning,
                ),
              ),
            ),
          if (failed > 0)
            Text(
              tr('{0} columns fail and carry their number in the model')
                  .replaceAll('{0}', '$failed'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.error,
              ),
            )
          else
            // Nothing is selected, and that is not a fault: the green this used
            // to be printed in is the colour of a check that passed, and a man
            // read "no column fails" as a problem with his columns. It says what
            // it means now, and the green is kept for a check that passed.
            Text(
              _pickedLabel ?? tr('nothing selected - tap any part to see it'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _pickedLabel == null ? p.textSecondary : p.textPrimary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(Palette p, String label, bool on, VoidCallback tap) => Padding(
    padding: const EdgeInsets.only(right: Space.xs, top: Space.xs),
    child: GestureDetector(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.brand : p.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? p.brand : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: on ? p.onBrand : p.textSecondary,
          ),
        ),
      ),
    ),
  );
}

/// The camera in one immutable value: the turn, the height it is seen from, the
/// zoom, and the slide. Immutable so a frame is a value the canvas compares,
/// not a set of fields it has to trust.
@immutable
class _Cam {
  const _Cam({
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.pan,
  });

  final double yaw, pitch, zoom;
  final Offset pan;

  _Cam copyWith({double? yaw, double? pitch, double? zoom, Offset? pan}) =>
      _Cam(
        yaw: yaw ?? this.yaw,
        pitch: pitch ?? this.pitch,
        zoom: zoom ?? this.zoom,
        pan: pan ?? this.pan,
      );
}
