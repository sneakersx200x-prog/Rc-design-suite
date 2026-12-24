@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/design/beam_drawings.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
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

  testWidgets('the footing, plan and section, from the design', (tester) async {
    final design = FootingsProject(
      config: const FootingsConfig(
        qAllow: 250,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
      ),
    ).design();
    final f = design.results.first;

    // ignore: avoid_print
    print(
      'ENGINE ${f.code} B=${f.sizeBM} L=${f.sizeLM} t=${f.thicknessMm} '
      'col=${f.columnBMm}x${f.columnHMm} bar=${design.config.footingBarMm} '
      'spacingB=${f.spacingB} spacingL=${f.spacingL} '
      'barsB=${f.barsB} barsL=${f.barsL} cover=${design.config.coverMm}',
    );

    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: Center(
            child: SizedBox(
              width: 400,
              height: 420,
              child: FootingDrawing(
                sizeBM: f.sizeBM,
                sizeLM: f.sizeLM,
                thicknessMm: f.thicknessMm,
                columnBMm: f.columnBMm,
                columnHMm: f.columnHMm,
                barDiaMm: design.config.footingBarMm,
                spacingBMm: f.spacingB,
                spacingLMm: f.spacingL,
                coverMm: design.config.coverMm,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(FootingDrawing),
      matchesGoldenFile('goldens/shot_footing.png'),
    );
  });

  testWidgets('the beam section and its cage, from the design', (tester) async {
    final line = ContinuousBeam([
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
    ]).solve();
    const inp = BeamDesignInputs();
    final d = designBeamLine(line, inp);
    final rows = beamBarSchedule(
      name: 'X1',
      spanM: 5,
      asBottomMm2: d.asPosMm2,
      asTopMm2: d.asNegMm2,
      asMinMm2: d.asMinMm2,
      bottomDiameters: [inp.bottomBarMm],
      topDiameters: [inp.topBarMm],
    );
    final bottom = rows[0], top = rows[1];

    // ignore: avoid_print
    print(
      'ENGINE beam b=${d.widthMm} h=${d.depthMm} cover=${inp.coverMm} '
      'stirrup=T${inp.stirrupMm}@${d.stirrupSpacingMm} '
      'bottom=${bottom.label} (As ${d.asPosMm2.toStringAsFixed(0)}) '
      'top=${top.label} (As ${d.asNegMm2.toStringAsFixed(0)}) '
      'span=5.00',
    );

    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: Center(
            child: SizedBox(
              width: 400,
              height: 260,
              child: BeamSectionDrawing(
                widthMm: d.widthMm,
                depthMm: d.depthMm,
                coverMm: inp.coverMm,
                stirrupDiaMm: inp.stirrupMm,
                stirrupSpacingMm: d.stirrupSpacingMm,
                bottom: bottom,
                top: top,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BeamSectionDrawing),
      matchesGoldenFile('goldens/shot_beam_section.png'),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: Center(
            child: SizedBox(
              width: 460,
              height: 300,
              child: BeamCage3D(
                spanMm: 5000,
                widthMm: d.widthMm,
                depthMm: d.depthMm,
                coverMm: inp.coverMm,
                stirrupDiaMm: inp.stirrupMm,
                stirrupSpacingMm: d.stirrupSpacingMm,
                bottom: bottom,
                top: top,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BeamCage3D),
      matchesGoldenFile('goldens/shot_beam_cage.png'),
    );
  });

  testWidgets('the building, in three dimensions, from the model', (
    tester,
  ) async {
    final model = BuildingModel();
    // ignore: avoid_print
    print(
      'ENGINE building floors=${model.floors} '
      'storey=${model.storeyHeightM} columns=${model.columns.length}',
    );
    final p = Palette.dark;
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: p.background,
          body: Center(
            child: SizedBox(
              width: 420,
              height: 400,
              child: Building3D(
                model: model,
                yaw: 0.6,
                ground: p.background,
                soft: p.textSecondary,
                ink: p.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Building3D),
      matchesGoldenFile('goldens/shot_building_3d.png'),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: p.background,
          body: Center(
            child: SizedBox(
              width: 420,
              height: 400,
              child: Building3D(
                model: model,
                yaw: 0.6,
                wireframe: true,
                ground: p.background,
                soft: p.textSecondary,
                ink: p.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Building3D),
      matchesGoldenFile('goldens/shot_building_wireframe.png'),
    );
  });

  testWidgets('the beam page carries the section and the cage', (tester) async {
    final model = BuildingModel();
    final line = model.beamLines.first;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.dark),
        darkTheme: appTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.dark,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: BeamLineScreen(line: line, model: model),
      ),
    );
    await tester.pumpAndSettle();
    // The two cards sit under the diagram card; scroll them into the frame.
    // Far enough that the section card is whole in the frame: the card is
    // 300 tall now, and a capture that cuts its top is a picture of half a
    // drawing.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BeamLineScreen),
      matchesGoldenFile('goldens/shot_beam_page_drawings.png'),
    );
  });
}
