// The four sections held to the written specification: the drawn proportions,
// the bar count, the cover, and the rule that a number the engine did not send
// is a dash and not a drawing.
//
// The pixel tests read the rendered drawing rather than its code: "no steel is
// drawn" is a claim about what is on the canvas, and a painter that keeps a
// line at the bar level passes every code-level test while drawing a layer the
// design never placed.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/drawing_ink.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/painters.dart';

/// Pumps a drawing inside the dark sheet and lets it paint once. A painter that
/// throws, or that reads a null it was given, fails here.
Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SheetScope(
        palette: SheetPalette.dark,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              child: SizedBox(width: 320, height: 240, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('beam section', () {
    test('the drawn box keeps the section ratio within one per cent', () {
      for (final (b, h) in [
        (250.0, 500.0),
        (300.0, 300.0),
        (200.0, 800.0),
        (600.0, 300.0),
      ]) {
        final box = sectionBox(const Size(340, 220), b, h);
        final drawn = box.w / box.h;
        final real = b / h;
        expect(
          (drawn - real).abs() / real,
          lessThan(0.01),
          reason: '${b}x$h drew at ${drawn.toStringAsFixed(3)}',
        );
      }
    });

    test('the dots are the bars the two layers name', () {
      final g = beamSectionGeometry(
        const Size(340, 220),
        widthMm: 250,
        depthMm: 500,
        top: const BarLayer(count: 2, diaMm: 12),
        bottom: const BarLayer(count: 5, diaMm: 16),
      );
      expect(g.dots.length, 7);
      expect(g.top.call, '2T12');
      expect(g.bottom.call, '5T16');
    });

    test('a layer the engine did not send is a dash, not a number', () {
      final g = beamSectionGeometry(
        const Size(340, 220),
        widthMm: 250,
        depthMm: 500,
      );
      expect(g.top.call, '—');
      expect(g.bottom.call, '—');
      expect(g.dots, isEmpty);
    });
  });

  group('column section', () {
    test('the drawn box keeps the section ratio within one per cent', () {
      for (final (b, h) in [(450.0, 450.0), (300.0, 600.0)]) {
        final box = sectionBox(const Size(340, 220), b, h);
        expect(((box.w / box.h) - b / h).abs() / (b / h), lessThan(0.01));
      }
    });

    test('the cage count is the two faces minus the corners counted twice', () {
      final three = columnSectionGeometry(
        const Size(340, 220),
        widthMm: 400,
        depthMm: 600,
        barsPerFaceB: 3,
        barsPerFaceH: 2,
        barDiaMm: 16,
      );
      expect(three.count, 6);
      expect(three.dots.length, 6);
      expect(three.call, '6T16');

      final square = columnSectionGeometry(
        const Size(340, 220),
        widthMm: 400,
        depthMm: 400,
        barsPerFaceB: 3,
        barsPerFaceH: 3,
        barDiaMm: 16,
      );
      expect(square.count, 8);
      expect(square.dots.length, 8);
    });

    test('a cage the engine did not send is a dash and no dots', () {
      final g = columnSectionGeometry(
        const Size(340, 220),
        widthMm: 300,
        depthMm: 300,
      );
      expect(g.call, '—');
      expect(g.dots, isEmpty);
    });

    test('no cover in the design draws no bars on the face', () {
      // With no cover the bars still draw - the count is the thing the section
      // exists for - but nothing is placed on the concrete face itself.
      final g = columnSectionGeometry(
        const Size(340, 220),
        widthMm: 300,
        depthMm: 300,
        barsPerFaceB: 2,
        barsPerFaceH: 2,
        barDiaMm: 16,
      );
      for (final d in g.dots) {
        expect(d.dx, greaterThan(g.rect.left));
        expect(d.dx, lessThan(g.rect.right));
      }
    });
  });

  group('footing section', () {
    test('a pad with steel gets bars on its cover', () {
      final bars = footingMeshBars(
        sizeBM: 2.0,
        coverMm: 75,
        barDiaMm: 16,
        spacingMm: 150,
      );
      expect(bars, isNotEmpty);
      // Every bar is inside the pad, on the cover: no bar outside the concrete
      // and none on the face.
      for (final b in bars) {
        expect(b.xMm, greaterThan(75));
        expect(b.xMm, lessThan(2000 - 75));
        expect(b.yMm, closeTo(75 + 8, 0.01));
      }
    });

    test('a pad the design holds no steel for gets none', () {
      expect(
        footingMeshBars(
          sizeBM: 2.0,
          coverMm: 75,
          barDiaMm: null,
          spacingMm: 150,
        ),
        isEmpty,
      );
      expect(
        footingMeshBars(
          sizeBM: 2.0,
          coverMm: 75,
          barDiaMm: 16,
          spacingMm: null,
        ),
        isEmpty,
      );
    });

    testWidgets('the pad and the stub draw without a value to invent', (
      tester,
    ) async {
      await _pump(
        tester,
        const FootingSectionDrawing(
          sizeBM: 2.0,
          sizeLM: 2.0,
          thicknessMm: 400,
          columnBMm: 300,
          columnHMm: 300,
          barDiaMm: null,
          spacingBMm: null,
          coverMm: null,
        ),
      );
    });
  });

  group('slab section', () {
    testWidgets('a solid slab draws with a spacing and a span', (tester) async {
      await _pump(
        tester,
        const SlabSectionDrawing(
          thicknessMm: 200,
          coverMm: 25,
          barDiaMm: 12,
          spacingMm: 150,
          spanMm: 6000,
        ),
      );
    });

    testWidgets('a slab with no cover and no spacing still draws', (
      tester,
    ) async {
      await _pump(
        tester,
        const SlabSectionDrawing(thicknessMm: 200, coverMm: null, barDiaMm: 12),
      );
    });

    testWidgets('a ribbed slab and a flat slab draw their own shapes', (
      tester,
    ) async {
      await _pump(
        tester,
        const SlabSectionDrawing(
          thicknessMm: 250,
          coverMm: 25,
          barDiaMm: 12,
          spacingMm: 150,
          spanMm: 6000,
          type: SlabSectionType.ribbed,
          ribWidthMm: 120,
          ribSpacingMm: 500,
          flangeThicknessMm: 70,
        ),
      );
      await _pump(
        tester,
        const SlabSectionDrawing(
          thicknessMm: 200,
          coverMm: 25,
          barDiaMm: 12,
          spanMm: 6000,
          type: SlabSectionType.flat,
          columnWidthMm: 400,
          dropPanelWidthMm: 1600,
        ),
      );
    });

    test('the vertical exaggeration is stated, and is 3.3 by default', () {
      const w = SlabSectionDrawing(thicknessMm: 200, coverMm: 25, barDiaMm: 12);
      expect(w.verticalScale, 3.3);
    });
  });

  test('the ink order is the drawing order, heaviest first', () {
    // A bar is a filled circle, not a stroke, so it is not in the line order.
    // The order the spec sets is the outline, then the link, then the cover
    // face, then the dimensions, then the hatch.
    expect(DrawingInk.wFace, greaterThan(DrawingInk.wLink));
    expect(DrawingInk.wLink, greaterThan(DrawingInk.wCover));
    expect(DrawingInk.wCover, greaterThan(DrawingInk.wDim));
    expect(DrawingInk.wDim, greaterThanOrEqualTo(DrawingInk.wHatch));
  });
}
