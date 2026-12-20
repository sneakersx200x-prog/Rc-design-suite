import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'beam_line_screen.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'frame_loads_screen.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';

// Beams, from the app's own model: every beam line in the building, its load,
// its section and its steel, with no workbook in the path. His file stays the
// reference the app is checked against; it is not the thing that makes a beam
// appear.
//
// The line design is the same one BeamLineScreen draws: the panel reduction for
// the slab, the wall and the beam's own weight, both factored, solved as a
// continuous beam over the line's own spans.
class BeamsScreen extends StatefulWidget {
  const BeamsScreen({super.key});

  @override
  State<BeamsScreen> createState() => _BeamsScreenState();
}

class _BeamsScreenState extends State<BeamsScreen> {
  /// The building the project holds: its own bays, floors and load, so a grid
  /// he typed is the grid the beams are designed on. With no project it opens
  /// on the app's default building rather than on nothing.
  /// The areal load he sets is the project's, and the lines are designed on it.
  late double loadKnm2 = AppState.instance.number('model', 'designLoadKnm2', 12.853);

  late BuildingModel model = BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    designLoadKnm2: loadKnm2,
  );

  void _setLoad(double v) {
    AppState.instance.touch('model', 'designLoadKnm2', v);
    setState(() => model = BuildingModel(
          xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
          ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
          floors: AppState.instance.number('model', 'floors', 5).round(),
          storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
          designLoadKnm2: v,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final lines = model.beamLines;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: Text(tr('Beams')),
        actions: [
          IconButton(
            tooltip: tr('Frame loads'),
            icon: const Icon(Icons.stacked_line_chart),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FrameLoadsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          Row(children: [
            Expanded(
              child: Text(tr('Every beam line in the model, designed by the app'),
                  style: Type.body(p)),
            ),
          ]),
          const SizedBox(height: Space.xs),
          Text(
            tr('No file is needed for this list. The load is the panel reduction for the slab plus the '
                'wall and the beam\'s own weight, both factored; the analysis is a continuous beam over '
                'each line\'s own spans. Tap a line for its shear, moment and steel.'),
            style: Type.caption(p),
          ),
          const SizedBox(height: Space.md),
          Row(children: [
            Expanded(child: Text(tr('Design load'), style: Type.caption(p))),
            SizedBox(
              width: 96,
              child: TextField(
                controller: TextEditingController(text: loadKnm2.toStringAsFixed(2)),
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: Type.value(p).copyWith(fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  suffixText: 'kN/m²',
                  suffixStyle: Type.caption(p),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.control),
                      borderSide: BorderSide(color: p.border)),
                ),
                onSubmitted: (t) {
                  final v = double.tryParse(t.trim());
                  if (v != null && v > 0) _setLoad(v);
                },
              ),
            ),
          ]),
          const SizedBox(height: Space.lg),
          for (final line in lines) ...[
            _LineRow(
              line: line,
              design: designBeamLineWithLoads(model, line,
                  columnWidthM: model.columnSideM),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => BeamLineScreen(line: line, model: model))),
            ),
            const SizedBox(height: Space.sm),
          ],
        ],
      ),
    );
  }
}

/// A number inside an Arabic sentence: isolated so the line cannot reorder it.
String _num(String v) => isArabic ? sym(v) : v;

/// The line's place in the screen's language, read from the line itself.
String _axisLabel(BeamLine line) {
  final grid = RegExp(r'grid line ([0-9.]+)').firstMatch(line.axis)?.group(1) ?? '';
  final alongX = line.axis.contains('along X');
  return trf(alongX ? 'along X, on grid line {0} m' : 'along Y, on grid line {0} m', [_num(grid)]);
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line, required this.design, required this.onTap});

  final BeamLine line;
  final BeamLineDesign design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final d = design.design;
    final spans = line.beams.map((b) => b.spanM.toStringAsFixed(1)).join(' + ');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: p.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(line.name, style: Type.body(p).copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(_axisLabel(line), style: Type.caption(p))),
            Text(sizePair(d.widthMm.toStringAsFixed(0), d.depthMm.toStringAsFixed(0)),
                style: Type.value(p).copyWith(fontSize: 14)),
          ]),
          const SizedBox(height: 2),
          Text(
              trf('spans {0} m  ·  load {1} kN/m  ·  As {2} bottom, {3} top mm²', [
                _num(spans),
                _num(design.designLoadKNm.toStringAsFixed(2)),
                _num(d.asPosMm2.toStringAsFixed(0)),
                _num(d.asNegMm2.toStringAsFixed(0)),
              ]),
              style: Type.caption(p)),
          if (d.governing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  d.governingKey.isEmpty
                      ? d.governing
                      : trf(d.governingKey, d.governingArgs.map(_num).toList()),
                  style: Type.caption(p).copyWith(fontSize: 9.5)),
            ),
        ]),
      ),
    );
  }
}
