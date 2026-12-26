import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/portal_frame_engine.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/portal_frame_steel.dart';

import 'app_frame.dart';

// The joint's steel, after the reader asked for a drawing that carries what it
// was drawn for: the member depths, the cover, the dimensions, and the steel.
//
// The assertions are about the numbers the drawing was handed, not about how it
// draws them: every one of them comes from the engine or from a field on the
// screen, and a drawing that is handed a number nobody computed is the defect
// this test exists to catch.

const _input = PortalFrameInput(
  spanM: 6,
  heightM: 4,
  beamWidthMm: 250,
  beamDepthMm: 600,
  columnWidthMm: 300,
  columnDepthMm: 500,
  deadKNm: 20,
  liveKNm: 10,
  fcu: 35,
  fy: 460,
  coverMm: 50,
  topBarMm: 16,
  bottomBarMm: 16,
  stirrupMm: 8,
  columnBarMm: 16,
  columnFaceBars: 2,
  columnSideBars: 1,
  base: PortalBase.fixed,
  jointType: PortalJointType.type1,
  confinement: PortalConfinement.fourFaces,
  columnContinuous: true,
);

Future<void> _open(WidgetTester tester) async {
  AppState.instance.project = null;
  final project = AppState.instance.startProjectIfNone('portal steel test');
  project.setValue('slab', 'fcu', 35.0);
  project.setValue('slab', 'fy', 460.0);
  addTearDown(() => AppState.instance.project = null);
  await tester.pumpWidget(appFrame(const PortalFrameScreen(), language: 'ar'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Iterable<T> _painters<T>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<T>();

Future<void> _toSteel(WidgetTester tester) async {
  // The joint steel lives on the drawing stage.
  await tester.tap(find.text('الرسم'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  final list = find
      .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(
    find.text('الوصلة وحديدها'),
    400,
    scrollable: list,
  );
  await tester.pump();
}

void main() {
  test('the joint view takes every number from the design', () {
    final d = designPortalFrame(_input);
    final steel = PortalJointSteel.of(d);

    // The member depths and the cover are what the drawing is dimensioned on.
    expect(steel.beamDepthMm, 600);
    expect(steel.columnDepthMm, 500);
    expect(steel.coverMm, 50);

    // The anchorage: the engine's offered length and the bar it is offered to.
    expect(steel.columnBarAvailableMm, d.continuity.columnBarAvailableMm);
    expect(steel.columnBarLdMm, d.continuity.columnBarLdMm);
    expect(steel.columnBarAnchored, d.continuity.columnBarAnchored);

    // The ties are the engine's: the joint's hoops and the beam's support tie.
    expect(steel.hoopDiaMm, d.hoops.diaMm);
    expect(steel.hoopSpacingMm, d.hoops.spacingMm);
    expect(steel.hoopCount, d.hoops.count);
    expect(steel.beamStirrupSpacingMm, d.beam.tie.spacingEndMm);

    // The counts are the engine's required area over one entered bar, never a
    // number this screen chose.
    final oneTop = 3.141592653589793 * 16 * 16 / 4;
    expect(steel.beamTopBars, (d.beam.asNegLeft / oneTop).ceil().clamp(2, 12));
    expect(steel.beamBottomBars, (d.beam.asPos / oneTop).ceil().clamp(2, 12));

    // The bar is drawn to the concrete's steel, never past the top bars, and
    // the offered length it is measured against is the engine's.
    expect(
      steel.columnBarDrawnMm,
      lessThanOrEqualTo(steel.columnBarReachMm + 1e-9),
    );
    expect(steel.columnBarReachMm, 550);
  });

  testWidgets('the screen draws the joint steel with the engine numbers', (
    tester,
  ) async {
    await _open(tester);
    await _toSteel(tester);

    final painter = _painters<PortalJointSteelPainter>(tester).single;
    expect(painter.steel.beamDepthMm, 600);
    expect(painter.steel.columnDepthMm, 500);
    expect(painter.steel.coverMm, 50);
    expect(painter.steel.hoopSpacingMm, 100);
    expect(painter.steel.columnBarAvailableMm, 550);

    // The legend names the steel the drawing shows, in the reader's language,
    // and it sits under the drawing where a reader looks after the picture.
    await tester.scrollUntilVisible(
      find.textContaining('c = 50 mm'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    expect(find.textContaining('Ø8@100'), findsOneWidget);
    expect(find.textContaining('Ø16'), findsOneWidget);
    expect(find.textContaining('c = 50 mm'), findsOneWidget);
    // The screen holds a timer (the project's save debounce); let it fire
    // before the tree is disposed.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('typing a member size redraws the joint at that size', (
    tester,
  ) async {
    await _open(tester);

    // The fourth field on the sheet is the beam's depth. Typing 800 must reach
    // the joint drawing, which dimensions the beam it was drawn for.
    await tester.enterText(find.byType(TextField).at(3), '800');
    await tester.pump();
    await _toSteel(tester);
    await tester.pump();

    expect(
      _painters<PortalJointSteelPainter>(tester).single.steel.beamDepthMm,
      800,
    );
    await tester.pump(const Duration(seconds: 2));
  });
}
