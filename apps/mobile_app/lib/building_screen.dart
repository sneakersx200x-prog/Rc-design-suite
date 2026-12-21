import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'design/building_3d.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';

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
          title: Text(tr('The building in 3D'),
              style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
        ),
        body: BuildingModelView(model: model),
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
  late final BuildingModel _model = widget.model ?? BuildingModel();
  late final ColumnConvergence _convergence = convergeColumns(_model);

  double _yaw = 0;
  double _zoom = 1;
  double? _cutX;
  int? _floor;
  double _scaleStart = 1;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final design = _convergence.design;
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
                    fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic']),
                ground: p.background,
                soft: p.textSecondary,
                ink: p.textPrimary,
              ),
            ),
          ),
          _controls(p),
        ],
      ),
    );
  }

  /// The verdict each column carries, in the model, where it stands.
  List<B3Marker> _markers(ColumnsDesign design, Palette p) {
    final out = <B3Marker>[];
    for (final node in _model.columns) {
      final rows = design.groups.where((g) => g.code.startsWith(node.id));
      if (rows.isEmpty) continue;
      final worst = rows
          .map((g) => g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil)
          .reduce((a, b) => a > b ? a : b);
      final failed = worst > 1.0;
      out.add(B3Marker(
        node.xM,
        node.yM,
        _model.heightM,
        node.id,
        failed ? p.error : (worst > 0.95 ? p.warning : p.success),
        failed: failed,
      ));
    }
    return out;
  }

  Widget _controls(Palette p) {
    final failed = _markers(_convergence.design, p).where((m) => m.failed).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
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
                color: p.textSecondary),
          ),
          Row(children: [
            Text(tr('Section'),
                style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary)),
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
            Text(_cutX == null ? tr('whole') : '${_cutX!.toStringAsFixed(1)} m',
                style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 12,
                    color: p.textPrimary)),
          ]),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _chip(p, tr('All floors'), _floor == null, () => setState(() => _floor = null)),
              for (var f = 0; f < _model.floors; f++)
                _chip(p, '${f + 1}', _floor == f, () => setState(() => _floor = f)),
            ]),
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
                color: failed == 0 ? p.success : p.error),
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
            child: Text(label,
                style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: on ? Colors.white : p.textSecondary)),
          ),
        ),
      );
}
