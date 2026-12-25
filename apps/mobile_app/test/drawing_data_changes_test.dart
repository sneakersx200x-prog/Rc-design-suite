// A drawing that does not change when its data changes is not drawing the data.
//
// The workbook painters were all `const` with no fields: a 1.5 x 1.5 footing and
// a 3.0 x 2.4 footing came out as the same picture, and the only thing that
// differed was the number printed under it. These tests render each drawing
// twice, with two real designs, and fail if the two pictures are identical.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/design/bar_layer.dart';
import 'package:astruct/design/beam_drawings.dart';
import 'package:astruct/design/combined_footing_drawing.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/pile_cap_drawing.dart';
import 'package:astruct/design/pile_cap_section_drawing.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/slab_drawing.dart';
import 'package:astruct/slab_schedule.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/painters.dart' as painters;
import 'package:astruct/pile_cap_engine.dart';

Future<Uint8List> _render(WidgetTester tester, Widget child) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAstructTheme(Brightness.dark),
      home: Scaffold(
        backgroundColor: SheetPalette.dark.ground,
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: Container(
              width: 340,
              height: 260,
              color: SheetPalette.dark.ground,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  // toImage needs a real async gap, which the widget tester's fake clock does
  // not give it: without runAsync the await never completes.
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  });
  return png!;
}

void main() {
  testWidgets('a 1.5 x 1.5 footing and a 3.0 x 2.4 footing are two drawings', (
    tester,
  ) async {
    final small = await _render(
      tester,
      const FootingPlanDrawing(
        sizeBM: 1500,
        sizeLM: 1500,
        columnBMm: 400,
        columnHMm: 400,
        barDiaMm: 16,
        spacingBMm: 150,
        spacingLMm: 150,
        coverMm: 50,
      ),
    );
    final big = await _render(
      tester,
      const FootingPlanDrawing(
        sizeBM: 2400,
        sizeLM: 3000,
        columnBMm: 400,
        columnHMm: 400,
        barDiaMm: 16,
        spacingBMm: 150,
        spacingLMm: 150,
        coverMm: 50,
      ),
    );
    expect(small, isNot(equals(big)));
  });

  testWidgets('a 250 x 500 beam and a 300 x 700 beam are two drawings', (
    tester,
  ) async {
    BeamBarLayout layer(double mm2, double width, List<double> sheet) =>
        beamBarLayout(
          requiredMm2: mm2,
          widthMm: width,
          coverMm: 25,
          sheetMm: sheet,
          stirrupMm: 10,
        );

    final shallow = await _render(
      tester,
      BeamSectionDrawing(
        widthMm: 250,
        depthMm: 500,
        coverMm: 25,
        stirrupDiaMm: 10,
        stirrupSpacingMm: 200,
        bottom: layer(516, 250, const [16]),
        top: layer(720, 250, const [12]),
      ),
    );
    final deep = await _render(
      tester,
      BeamSectionDrawing(
        widthMm: 300,
        depthMm: 700,
        coverMm: 25,
        stirrupDiaMm: 10,
        stirrupSpacingMm: 200,
        bottom: layer(516, 300, const [16]),
        top: layer(720, 300, const [12]),
      ),
    );
    expect(shallow, isNot(equals(deep)));
  });

  testWidgets('a 450 square column and a 300 x 600 column are two drawings', (
    tester,
  ) async {
    final square = await _render(
      tester,
      const ColumnSectionDrawing(
        bMm: 450,
        hMm: 450,
        bars: 10,
        barsPerFaceB: 5,
        barsPerFaceH: 2,
        coverMm: 25,
        barDiaMm: 16,
        stirrupDiaMm: 8,
        linkSpacingMm: 100,
      ),
    );
    final oblong = await _render(
      tester,
      const ColumnSectionDrawing(
        bMm: 300,
        hMm: 600,
        bars: 10,
        barsPerFaceB: 5,
        barsPerFaceH: 2,
        coverMm: 25,
        barDiaMm: 16,
        stirrupDiaMm: 8,
        linkSpacingMm: 100,
      ),
    );
    expect(square, isNot(equals(oblong)));
  });

  testWidgets('two combined footings of different length are two drawings', (
    tester,
  ) async {
    Widget combined(double lengthMm) => CombinedFootingDrawing(
      lengthMm: lengthMm,
      widthMm: 2400,
      thicknessMm: 900,
      c1xMm: 500,
      c1yMm: 400,
      c2xMm: 500,
      c2yMm: 400,
      a1Mm: 1200,
      a2Mm: 1200,
      spacingMm: 5000,
      resultantFromC1Mm: 2400,
      qMaxKnm2: 220,
      qMinKnm2: 140,
      coverMm: 75,
      bottomBar: const BarLayer(count: 12, diaMm: 16),
      bottomSpacingMm: 150,
      topBar: const BarLayer(count: 5, diaMm: 12),
      topSpacingMm: 200,
      transverseAsPerM2: 1200,
    );

    final short = await _render(tester, combined(6000));
    final long = await _render(tester, combined(9000));
    expect(short, isNot(equals(long)));
  });

  testWidgets('a 200 slab and a 350 slab are two drawings', (tester) async {
    Widget slab(double t, double cover, double barDia) => SlabSectionDrawing(
      thicknessMm: t,
      coverMm: cover,
      barDiaMm: barDia,
      spacingMm: 150,
      spanMm: 6000,
      beamWidthMm: 250,
      beamDepthMm: 500,
      topDiaMm: 12,
      topSpacingMm: 200,
    );

    final thin = await _render(tester, slab(200, 20, 12));
    final thick = await _render(tester, slab(350, 30, 16));
    expect(thin, isNot(equals(thick)));
  });

  testWidgets('two footing sections are two drawings', (tester) async {
    Widget section(double thicknessMm, double coverMm, double barDiaMm) =>
        FootingSectionDrawing(
          sizeBM: 1500,
          sizeLM: 1500,
          thicknessMm: thicknessMm,
          columnBMm: 400,
          columnHMm: 400,
          barDiaMm: barDiaMm,
          spacingBMm: 150,
          coverMm: coverMm,
        );

    final thin = await _render(tester, section(300, 50, 12));
    final thick = await _render(tester, section(700, 75, 16));
    expect(thin, isNot(equals(thick)));
  });

  testWidgets('two pile caps are two drawings, and their steel is on them', (
    tester,
  ) async {
    Widget cap(double lengthMm, double widthMm, double puKn) {
      // A fixed aggregate size is a test fixture, not a default: the engine
      // has none (the project supplies it), and this test needs one number so
      // two drawings differ by the thing under test and nothing else.
      const base = PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 1400,
        coverMm: 75,
        maxAggregateMm: 20,
      );
      final input = PileCapInput(
        fcu: base.fcu,
        fy: base.fy,
        lengthMm: lengthMm,
        widthMm: widthMm,
        thicknessMm: base.thicknessMm,
        coverMm: base.coverMm,
        maxAggregateMm: base.maxAggregateMm,
        puKn: puKn,
        mxKnm: 0,
        myKnm: 0,
      );
      final d = PileCapDesign.tryFrom(input)!;
      return PileCapPlanDrawing(
        input: input,
        bottomX: BarLayer(count: d.barsX, diaMm: input.bottomBarMm),
        bottomY: BarLayer(count: d.barsY, diaMm: input.bottomBarMm),
        spacingXMm: d.spacingX,
        spacingYMm: d.spacingY,
      );
    }

    final short = await _render(tester, cap(6000, 2400, 4000));
    final long = await _render(tester, cap(9000, 2400, 4000));
    expect(short, isNot(equals(long)));

    // The same cap with heavier steel is a different drawing: the bars and the
    // call come from the design, not from the frame.
    final light = await _render(tester, cap(6000, 2400, 2000));
    final heavy = await _render(tester, cap(6000, 2400, 8000));
    expect(light, isNot(equals(heavy)));
  });

  testWidgets('two cap sections are two drawings', (tester) async {
    Widget section(double lengthMm, double thicknessMm, double puKn) {
      final input = PileCapInput(
        fcu: 30,
        fy: 400,
        lengthMm: lengthMm,
        widthMm: 2400,
        thicknessMm: thicknessMm,
        coverMm: 75,
        maxAggregateMm: 20,
        puKn: puKn,
        mxKnm: 0,
        myKnm: 0,
      );
      final d = PileCapDesign.tryFrom(input)!;
      return PileCapSectionDrawing(
        input: input,
        bottomBar: BarLayer(count: d.barsY, diaMm: input.bottomBarMm),
        spacingMm: d.spacingY,
      );
    }

    final short = await _render(tester, section(6000, 1400, 4000));
    final deep = await _render(tester, section(6000, 2000, 4000));
    expect(short, isNot(equals(deep)));

    final long = await _render(tester, section(9000, 1400, 4000));
    expect(short, isNot(equals(long)));
  });

  testWidgets('a 5.0 x 6.0 slab and a 4.0 x 7.5 slab are two plans', (
    tester,
  ) async {
    Widget plan(double shortSpan, double longSpan, double t) {
      final d = designTwoWaySolid(
        shortSpan: shortSpan,
        longSpan: longSpan,
        wuKnm2: 12.85,
        wDeadKnm2: 6.4,
        wLiveKnm2: 2.0,
        fcu: 30,
        fy: 400,
        coverMm: 20,
        barMm: 10,
        shortContinuity: 1,
        longContinuity: 1,
        thicknessOverrideMm: t,
      )!;
      final b = d.bars;
      final rows = slabBarSchedule(d);
      return CustomPaint(
        painter: SlabPlanPainter(
          longSpan: d.longSpan,
          shortSpan: d.shortSpan,
          bottomShort: b[0],
          topShort: b[1],
          bottomLong: b[2],
          topLong: b[3],
          topShortLengthMm: rows[1].cutMm,
          topLongLengthMm: rows[3].cutMm,
          coverMm: 20,
          thicknessMm: d.thickness,
          ink: SheetPalette.dark.ink,
          soft: SheetPalette.dark.muted,
          bar: SheetPalette.dark.brand,
          top: SheetPalette.dark.review,
        ),
        size: const Size(340, 260),
      );
    }

    final square = await _render(tester, plan(5.0, 6.0, 140));
    final long = await _render(tester, plan(4.0, 7.5, 180));
    expect(square, isNot(equals(long)));
  });

  testWidgets('the workbook painters draw their data, not a frame', (
    tester,
  ) async {
    final small = await _render(
      tester,
      CustomPaint(
        painter: const painters.BeamSectionPainter(
          widthMm: 250,
          depthMm: 500,
          coverMm: 25,
          bottom: BarLayer(count: 3, diaMm: 16),
          top: BarLayer(count: 4, diaMm: 12),
          linkDiaMm: 10,
          linkSpacingMm: 200,
        ),
        size: const Size(340, 260),
      ),
    );
    final large = await _render(
      tester,
      CustomPaint(
        painter: const painters.BeamSectionPainter(
          widthMm: 400,
          depthMm: 900,
          coverMm: 40,
          bottom: BarLayer(count: 6, diaMm: 20),
          top: BarLayer(count: 6, diaMm: 16),
          linkDiaMm: 12,
          linkSpacingMm: 150,
        ),
        size: const Size(340, 260),
      ),
    );
    expect(small, isNot(equals(large)));
  });
}
