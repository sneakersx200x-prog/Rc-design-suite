import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'continuous_beam.dart';
import 'design/continuous_beam_diagrams.dart';
import 'design/tokens.dart';

// One beam line, tapped from the model: its loading, its shear and its moment,
// solved by the app from the line's own spans and the load the model puts on
// it. The design moment is the continuity's, not wL^2/8.
class BeamLineScreen extends StatelessWidget {
  const BeamLineScreen({super.key, required this.line, required this.model});

  final BeamLine line;
  final BuildingModel model;

  ContinuousBeamResult get result => ContinuousBeam([
        for (final b in line.beams)
          BeamSpan(lengthM: b.spanM, wKnm: b.lineLoadKNm),
      ]).solve();

  @override
  Widget build(BuildContext context) {
    final r = result;
    final spans = line.beams.map((b) => b.spanM.toStringAsFixed(1)).join(' + ');
    return Scaffold(
      backgroundColor: MColors.navy950,
      appBar: AppBar(
        backgroundColor: MColors.navy950,
        elevation: 0,
        toolbarHeight: 60,
        foregroundColor: const Color(0xFFE8EFF8),
        title: Text('Beam ${line.name}',
            style: const TextStyle(
                fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 28),
        children: [
          Text(line.axis,
              style: const TextStyle(fontFamily: 'Manrope', fontSize: 11, color: Color(0xFF8CA0B8))),
          const SizedBox(height: 10),
          BeamDiagramCard(
            name: 'Beam ${line.name}',
            result: r,
            widthMm: model.beamWidthM * 1000,
            depthMm: model.beamDepthM * 1000,
          ),
          const SizedBox(height: 14),
          Text('$spans m, continuous over ${line.beams.length + 1} supports',
              style: const TextStyle(fontFamily: 'Manrope', fontSize: 11.5, color: Color(0xFF9FB2C7))),
          const SizedBox(height: 6),
          const Text(
            'The moments above are the elastic solution for this line: three-moment equation over its own '
            'spans, end supports pinned. The section is the model\'s provisional one until the beam engine '
            'sizes it. Shear reinforcement, deflection and the fire check are not on this screen yet.',
            style: TextStyle(fontFamily: 'Manrope', fontSize: 11.5, height: 1.45, color: Color(0xFF9FB2C7)),
          ),
        ],
      ),
    );
  }
}
