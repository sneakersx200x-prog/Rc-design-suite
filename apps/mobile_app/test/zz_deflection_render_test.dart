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

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
      },
    );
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
    await tester.tap(
      find.textContaining('The shear and side-steel checks').first,
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Deflection after finishes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(BeamLineScreen),
        matchesGoldenFile('goldens/beam_deflection_full.png'));
>>>>>>> 4ccb292 (goldens: the ten files that wrote to /downloads, into the repository with the rest)
  });
}
