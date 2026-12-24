@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the drawing is a building', (tester) async {
    await _loadFonts();
    // The walls the drawing produces, as the model holds them: the same
    // WallNodes the project's own list turns into. No store, no file IO - the
    // picture is of the building, not of the save.
    const corners = [
      (0.0, 0.0, 12.0, 0.0),
      (12.0, 0.0, 12.0, 8.0),
      (12.0, 8.0, 0.0, 8.0),
      (0.0, 8.0, 0.0, 0.0),
      (6.0, 0.0, 6.0, 8.0),
    ];
    final model = BuildingModel(
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 2,
      storeyHeightM: 3.1,
      walls: [
        for (var i = 0; i < corners.length; i++)
          WallNode(
            id: 'W${i + 1}',
            x0: corners[i].$1,
            y0: corners[i].$2,
            x1: corners[i].$3,
            y1: corners[i].$4,
            thicknessM: 0.25,
            heightM: 3.1,
          ),
      ],
    );

    tester.view.physicalSize = const Size(1080, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 360,
            child: Building3D(
              model: model,
              ground: const Color(0xFF0B1622),
              soft: const Color(0xFF8A97A6),
              ink: const Color(0xFFE8EFF8),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await expectLater(
      find.byType(Building3D),
      matchesGoldenFile('goldens/plan_drawn_3d.png'),
    );
  });
}
