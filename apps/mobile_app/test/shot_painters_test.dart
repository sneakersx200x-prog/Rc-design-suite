@Tags(['golden'])
library;

// The workbook painters, rendered so the ink and the numbers they draw are
// reviewed as a picture and not only as a constant.
//
//   flutter test test/shot_painters_test.dart --update-goldens
//
// These painters sit behind the influence views. Every number they print is the
// engine's, and the bars a layer draws are the bars its call names.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/painters.dart';

const _key = ValueKey('shot');

Widget _sheet(CustomPainter painter, {double w = 340, double h = 220}) {
  // The ground comes from the sheet palette the app draws on, never from a
  // literal here: a test that types its own background is testing a background
  // the user will never see.
  final ground = SheetPalette.dark.ground;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAstructTheme(Brightness.dark),
    home: Scaffold(
      backgroundColor: ground,
      body: Center(
        child: RepaintBoundary(
          key: _key,
          child: Container(
            width: w,
            height: h,
            color: ground,
            child: CustomPaint(painter: painter, size: Size(w, h)),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the beam section in the app ink', (tester) async {
    // Beam X1's own numbers, laid out by the engine.
    final bottom = beamBarLayout(
      requiredMm2: 516,
      widthMm: 250,
      coverMm: 25,
      sheetMm: const [16],
      stirrupMm: 10,
     nominalMaxAggMm: 20, );
    final top = beamBarLayout(
      requiredMm2: 720,
      widthMm: 250,
      coverMm: 25,
      sheetMm: const [12],
      stirrupMm: 10,
     nominalMaxAggMm: 20, );
    // ignore: avoid_print
    print(
      'ENGINE beam b=250 h=500 cover=25 bottom=${bottom.count}'
      'T${bottom.diameterMm.toStringAsFixed(0)} '
      'top=${top.count}T${top.diameterMm.toStringAsFixed(0)} link=T10@200',
    );

    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sheet(
        BeamSectionPainter(
          widthMm: 250,
          depthMm: 500,
          coverMm: 25,
          bottom: BarLayer(count: bottom.count, diaMm: bottom.diameterMm),
          top: BarLayer(count: top.count, diaMm: top.diameterMm),
          linkDiaMm: 10,
          linkSpacingMm: 200,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(_key),
      matchesGoldenFile('goldens/shot_painter_beam_section.png'),
    );
  });

  testWidgets('the column section in the app ink', (tester) async {
    final design = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(
        fcu: 30,
        fy: 400,
        nFloors: 3,
        hGroundM: 3.0,
        hTypicalM: 3.0,
      ),
    );
    final g = design.groups.first;
    // ignore: avoid_print
    print(
      'ENGINE column ${g.code} b=${g.bMm} h=${g.hMm} '
      'perFaceB=${g.barsPerFaceB} perFaceH=${g.barsPerFaceH} '
      'bar=T${g.barDiaMm.toStringAsFixed(0)} '
      'link=T${g.stirrupDiaMm.toStringAsFixed(0)}@${g.stirrupEndMm.toStringAsFixed(0)} '
      'cover=${design.config.coverMm}',
    );

    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sheet(
        ColumnSectionPainter(
          widthMm: g.bMm,
          depthMm: g.hMm,
          coverMm: design.config.coverMm,
          barsPerFaceB: g.barsPerFaceB,
          barsPerFaceH: g.barsPerFaceH,
          barDiaMm: g.barDiaMm,
          linkDiaMm: g.stirrupDiaMm,
          linkSpacingMm: g.stirrupEndMm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(_key),
      matchesGoldenFile('goldens/shot_painter_column_section.png'),
    );
  });
}
