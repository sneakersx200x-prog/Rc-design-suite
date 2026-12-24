@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the checks panel with the deflection row', (tester) async {
    // A project with a grid, the two grades, the cover and the loads: the
    // checks panel is a panel of a design, and the app designs nothing on
    // values nobody entered - a project with only a language and a theme is a
    // refusal, not a sheet with a panel on it.
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
        'model': {
          'xSpans': [5.0, 5.0, 5.0],
          'ySpans': [6.0, 6.0],
          'floors': 5,
          'storeyHeightM': 3.1,
        },
        'slab': {'fcu': 30.0, 'fy': 400.0},
        'cover': {
          'slab': 20.0,
          'beam': 25.0,
          'column': 25.0,
          'footing': 40.0,
          'slabThickness': 140.0,
          'columnLeast': 400.0,
          'fireHours': 2,
          'exposure': 'carbonation',
          'aggregate': 'carbonate',
          'aggregateSize': 20.0,
        },
      },
    );
    putLoadsFor(AppState.instance.project!, 12.853);
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final model = BuildingModel();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        builder: appSheetScope,
        home: BeamLineScreen(line: model.beamLines.first, model: model),
      ),
    );
    await tester.pumpAndSettle();
    // The sheet is a ListView: the panel's header is under the beam's own
    // numbers, so it is not built until it is scrolled to, and a finder that
    // returns nothing there is a list that has not reached it.
    final panel = find.textContaining('The shear and side-steel checks');
    for (var i = 0; i < 40 && panel.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.tap(panel.first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Deflection after finishes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BeamLineScreen),
      matchesGoldenFile('goldens/beam_deflection_full.png'),
    );
  });
}
