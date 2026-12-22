import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'footing_engine.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'design/building_3d.dart';
import 'design/system/tokens.dart';
import 'app_state.dart';
import 'l10n.dart';
import 'report/report_action.dart';
import 'report/set_from_model.dart';
import 'schedule_engine.dart';
import 'wall_engine.dart';
import 'walls_screen.dart';
import 'punching_screen.dart';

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Palette.of(Theme.of(context).brightness).surface,
      foregroundColor: Palette.of(Theme.of(context).brightness).textPrimary,
      elevation: 0,
      title: Text(
        tr('The building in 3D'),
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [_SetReportButton(model: model)],
    ),
    body: BuildingModelView(model: model),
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
    final footings = footingsForModel(model).config;
    if (covers.footingMm != footings.coverMm) {
      out.add(
        'Footing cover: the designs used ${footings.coverMm.toStringAsFixed(0)} mm, the '
        'screen holds ${covers.footingMm.toStringAsFixed(0)} mm. The footing sheets were built '
        'with the first.',
      );
    }
    if (model.loads.factoredKnm2 != model.designLoadKnm2) {
      out.add(
        'Areal load: the columns were sized on '
        '${model.designLoadKnm2.toStringAsFixed(3)} kN/m2, the loads screen now gives '
        '${model.loads.factoredKnm2.toStringAsFixed(3)} kN/m2.',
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
      final model = widget.model ?? BuildingModel();
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Design report', name),
        build: () => setForModel(
          model,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          isDemo: project == null,
          // The project's own walls, designed by the same engine the walls
          // screen uses, so the sheet in the set prints what the screen shows.
          walls: designWalls(projectWalls() ?? const [], demoWallConfig),
          wallConfig: demoWallConfig,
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
  ColumnConvergence get _design {
    final m = _model;
    final key =
        '${m.xSpans}|${m.ySpans}|${m.floors}|'
        '${m.storeyHeightM}|${m.designLoadKnm2}';
    if (key != _cacheKey || _cached == null) {
      _cacheKey = key;
      _cached = convergeColumns(m);
    }
    return _cached!;
  }

  /// The default view is turned a fifth of a turn anticlockwise, and that is a
  /// decision about what a person has to be able to see rather than a taste in
  /// angles. At zero the balcony leaves the facade edge-on and reads as a sliver
  /// of slab: it is in the frame, it is not occluded, and it still does not read
  /// as a balcony. Turned twenty degrees its length comes toward the viewer, so
  /// the rail runs across the picture instead of pointing at him, and the stair
  /// tower keeps its flights in view. The frame is the model's own bounding box,
  /// so a building with different spans, or a balcony on another facade, is
  /// still fitted whole.
  double _yaw = -20 * math.pi / 180;
  double _zoom = 1;
  double? _cutX;
  int? _floor;
  double _scaleStart = 1;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final design = _design.design;
    final markers = _markers(design, p);

    return ColoredBox(
      color: p.background,
      child: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onScaleStart: (_) => _scaleStart = _zoom,
              onScaleUpdate: (d) => setState(() {
                _yaw += d.focalPointDelta.dx * 0.008;
                if (d.scale != 1) {
                  _zoom = (_scaleStart * d.scale).clamp(0.6, 4.0);
                }
              }),
              child: Building3D(
                model: _model,
                onlyFloor: _floor,
                cutX: _cutX,
                yaw: _yaw,
                zoom: _zoom,
                markers: markers,
                labelStyle: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                ),
                ground: p.background,
                soft: p.textSecondary,
                ink: p.textPrimary,
              ),
            ),
          ),
          // The view removes a wall, and a view that removes structure has to
          // say so or it reads as a building with a missing wall. Both halves
          // are named: the wall is open, and the stair is drawn through the
          // structure behind it.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Text(
              tr(
                'The wall facing you is drawn open, and the flights are drawn '
                'through the structure so they can be seen. Nothing else is '
                'removed from the model.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10.5,
                height: 1.4,
                color: p.textSecondary,
              ),
            ),
          ),
          _controls(p),
        ],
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
            tr('drag to turn, pinch to zoom, and the plane cuts the building'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
              color: p.textSecondary,
            ),
          ),
          Row(
            children: [
              Text(
                tr('Section'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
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
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 12,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip(
                  p,
                  tr('All floors'),
                  _floor == null,
                  () => setState(() => _floor = null),
                ),
                for (var f = 0; f < _model.floors; f++)
                  _chip(
                    p,
                    '${f + 1}',
                    _floor == f,
                    () => setState(() => _floor = f),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            failed == 0
                ? tr('no column fails in this model')
                : tr('{0} columns fail and carry their number in the model')
                      .replaceAll('{0}', '$failed'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: failed == 0 ? p.success : p.error,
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
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: on ? Colors.white : p.textSecondary,
          ),
        ),
      ),
    ),
  );
}
