import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

void main() {
  testWidgets('the beam screen carries its section', (tester) async {
    tester.view.physicalSize = const Size(380 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    AppState.instance.project = Project(
      name: 'beam',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
        'slab': {'fcu': 30, 'fy': 400},
      },
    );
    AppState.instance.revision.value++;
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await tester.pumpWidget(
      appFrame(
        BeamLineScreen(line: m.beamLines.first, model: m),
        brightness: Brightness.light,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BeamLineScreen),
      matchesGoldenFile('/tmp/beam_section_shot.png'),
    );
  });
}
