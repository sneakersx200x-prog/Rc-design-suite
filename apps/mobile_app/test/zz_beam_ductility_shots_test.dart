@Tags(['golden'])
library;

// The ductility table on the beam line screen, drawn at 360 for each grade.
// The table only exists to be read, so it is rendered rather than asserted: a
// row that runs off the side or overlaps the next is not a table.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void projectWith(DuctilityLevel grade) {
  AppState.instance.project = Project(
    name: 'ductility shot',
    modules: {
      'beams': {'seismic': 'seismic'},
      kSeismicModule: {
        kSeismicInputKey: encodeSeismicInput(
          SeismicInput(
            place: 'Cairo',
            agG: 0.15,
            spectralType: SpectralType.type1,
            soil: SoilClass.c,
            importance: ImportanceGroup.ii,
            use: BuildingUse.residential,
            system: StructuralSystem.momentFrames,
            ductility: grade,
          ),
        ),
      },
    },
  );
}

void main() {
  setUpAll(_loadFonts);
  tearDown(() => AppState.instance.project = null);

  Future<void> shoot(WidgetTester t, DuctilityLevel grade, String name) async {
    projectWith(grade);
    t.view.physicalSize = const Size(360 * 3, 3000 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await t.pumpWidget(
      appFrame(
        BeamLineScreen(line: m.beamLines.first, model: m),
        brightness: Brightness.light,
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('limited ductility: the table at 200', (t) async {
    await shoot(t, DuctilityLevel.limited, 'beam_ductility_limited_360');
  });

  testWidgets('adequate ductility: the table at 150', (t) async {
    await shoot(t, DuctilityLevel.adequate, 'beam_ductility_adequate_360');
  });
}
