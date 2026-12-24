@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/design/system/tokens.dart';

// The column section as the app draws it, from the design's own numbers: the
// bars per face the engine placed, the cover the design uses, the link spacing
// the design chose. Nothing in this file types a bar count or a cover.

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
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

  testWidgets('the column section, drawn from the design', (tester) async {
    final design = modelColumnDesign(BuildingModel());
    final g = design.groups.firstWhere((g) => g.code == 'C1-G1');

    // ignore: avoid_print
    print(
      'ENGINE ${g.code} b=${g.bMm} h=${g.hMm} bars=${g.barCount} '
      'perFaceB=${g.barsPerFaceB} perFaceH=${g.barsPerFaceH} '
      'bar=${g.barDiaMm} link=${g.stirrupDiaMm} '
      'sEnd=${g.stirrupEndMm} sMid=${g.stirrupMidMm} '
      'cover=${design.config.coverMm}',
    );

    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: Center(
            child: SizedBox(
              width: 340,
              height: 220,
              child: ColumnSectionDrawing(
                bMm: g.bMm,
                hMm: g.hMm,
                bars: g.barCount,
                barsPerFaceB: g.barsPerFaceB,
                barsPerFaceH: g.barsPerFaceH,
                barDiaMm: g.barDiaMm,
                stirrupDiaMm: g.stirrupDiaMm,
                coverMm: design.config.coverMm,
                linkSpacingMm: g.stirrupEndMm,
                linkSpacingMidMm: g.stirrupMidMm,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(ColumnSectionDrawing),
      matchesGoldenFile('goldens/shot_column_section.png'),
    );
  });
}
