// The critical section for shear is a choice, and the screen has to say it.
//
// cl 6-3-1-6, p.6-37 (PDF 228, footer "صفحة رقم: ٦-٣٧") puts the critical
// section for shear at the support face in item (٢), and moves it to half the
// effective depth only where the reaction presses at the section (item (٣),
// fig 6-22). This beam takes the face. Before this row, the screen said "at the
// face" with no clause and no mention of the case it is not applying - an
// assumption the engineer could neither see nor check.
//
// The row is rendered, not asserted, in test/zz_beam_ductility_shots_test.dart;
// this test only pins that the words are on the screen.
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
import 'schedule_materials_fixture.dart';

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

void main() {
  setUpAll(_loadFonts);
  tearDown(() => AppState.instance.project = null);

  testWidgets('the screen names the critical section and the case it does not '
      'apply', (t) async {
    // The project carries its own seismic input, so it is built here rather
    // than by the fixture; the grades and the loads are the fixture's own,
    // because a beam with none of them is not designed and the screen would
    // print a refusal instead of a critical section.
    final p = Project(
      name: 'critical section',
      modules: {
        'beams': {'seismic': 'seismic'},
        kSeismicModule: {
          kSeismicInputKey: encodeSeismicInput(
            const SeismicInput(
              place: 'Cairo',
              agG: 0.15,
              spectralType: SpectralType.type1,
              soil: SoilClass.c,
              importance: ImportanceGroup.ii,
              use: BuildingUse.residential,
              system: StructuralSystem.momentFrames,
              ductility: DuctilityLevel.adequate,
            ),
          ),
        },
      },
    );
    p.setValue('slab', 'fcu', 30);
    p.setValue('slab', 'fy', 400);
    putHisLoads(p);
    AppState.instance.project = p;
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

    expect(find.text('Critical section, shear'), findsOneWidget);
    final body = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .join('\n');
    expect(body, contains('cl 6-3-1-6 (٢), p.6-37'));
    expect(body, contains('the support face'));
    // The case it is not applying, named rather than left to be assumed.
    expect(body, contains('item (٣)'));
    expect(body, contains('not been computed'));
  });
}
