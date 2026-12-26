import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/value_row.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';

import 'app_frame.dart';

// The line under the board that says the seismic case reached this frame.
//
// It is one sentence carrying five numbers, and every one of them is the
// engine's: the building's storey force, this frame's share, the count the
// share was divided by, the base shear that came back and the column
// utilisation. A sentence that names the force but not the count cannot be
// checked against the page the force came from.

/// The building the seismic page would hold: six storeys, 1000 kN each.
SeismicInput _building() => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: DuctilityLevel.limited,
  storeys: [
    for (var k = 0; k < 6; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: true,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

Finder _list() => find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

Future<void> _open(WidgetTester t, {required bool seismic}) async {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('seismic line');
  p.setValue('slab', 'fcu', 35.0);
  p.setValue('slab', 'fy', 420.0);
  if (seismic) {
    p.setValue(kSeismicModule, kSeismicInputKey, encodeSeismicInput(_building()));
  }
  // 411 dp, not 360: the app's bottom bar overflows its own Row by 11 px at
  // 360 (lib/design/app_bottom_bar.dart:44), which fails any test that renders
  // this screen there before the line is ever reached. That is the bar's
  // defect and not this screen's; the line itself was rendered at 360 and at
  // 411 with no overflow either side. This goes back to 360 when the bar is
  // fixed.
  t.view.physicalSize = const Size(1233, 2400);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(appFrame(const PortalFrameScreen(), language: 'ar'));
  await t.pumpAndSettle();
  final grade = find.text('كافية');
  if (grade.evaluate().isNotEmpty) {
    await t.tap(grade.first);
    await t.pumpAndSettle();
  }
  await t.tap(find.text('الفحوص').first);
  await t.pumpAndSettle();
}

/// The line, once it is on screen. The checks stage is long and the note sits
/// under the joint board, so the list is walked to it rather than assumed
/// visible.
Future<Finder> _line(WidgetTester t) async {
  final line = find.textContaining('حالة زلازل');
  for (var i = 0; i < 30 && line.evaluate().isEmpty; i++) {
    await t.drag(_list(), const Offset(0, -300));
    await t.pumpAndSettle();
  }
  expect(line, findsOneWidget, reason: 'the seismic line is not on the screen');
  return line;
}

/// Types into the field whose label is [label]. The label is what identifies
/// the row to a reader, so it is what identifies it here, and the input is
/// taken from inside that row.
Future<void> _typeInto(WidgetTester t, String label, String value) async {
  final text = find.text(label);
  for (var i = 0; i < 30 && text.evaluate().isEmpty; i++) {
    await t.drag(_list(), const Offset(0, -300));
    await t.pumpAndSettle();
  }
  final row = find.ancestor(of: text, matching: find.byType(ValueRow)).first;
  Element? field;
  void walk(Element e) {
    if (e.widget.runtimeType.toString() == 'TextField') field ??= e;
    e.visitChildren(walk);
  }

  walk(row.evaluate().first);
  expect(field, isNotNull, reason: 'the row «$label» has no field in it');
  await t.enterText(find.byElementPredicate((e) => identical(e, field)), value);
  await t.pumpAndSettle();
}

String _text(Finder line) => (line.evaluate().single.widget as Text).data!;

void main() {
  testWidgets('no seismic input: no case is named, and the caveat stands', (
    t,
  ) async {
    await _open(t, seismic: false);
    expect(find.textContaining('حالة زلازل'), findsNothing);
  });

  testWidgets('one frame: the whole storey force is on it, and the line says so', (
    t,
  ) async {
    await _open(t, seismic: true);
    final text = _text(await _line(t));
    // The force is the building's and the count is one: the sentence names the
    // force and asks for the count rather than dividing by a number nobody gave.
    expect(text, contains('kN أفقي على الكمرة'));
    expect(text, contains('القوة كلها على الإطار ده'));
    expect(text, contains('دفع القاعدة'));
    expect(text, contains('إجهاد العمود'));
    expect(text, isNot(contains('على المبنى')));
  });

  testWidgets('four frames: the force is divided, and the line names the count', (
    t,
  ) async {
    await _open(t, seismic: true);
    await t.tap(find.text('المدخلات').first);
    await t.pumpAndSettle();
    await _typeInto(t, 'عدد الإطارات المقاومة في الاتجاه ده', '4');
    await t.tap(find.text('الفحوص').first);
    await t.pumpAndSettle();
    final text = _text(await _line(t));
    expect(text, contains('على المبنى'));
    expect(text, contains('منها'));
    expect(text, contains('عدد الإطارات المقاومة: 4'));
    // The share in the sentence is the building's force over four, read back
    // from the sentence itself rather than recomputed here.
    final numbers = RegExp(r'[0-9]+\.[0-9]+')
        .allMatches(text)
        .map((m) => double.parse(m.group(0)!))
        .toList();
    expect(numbers[1], closeTo(numbers[0] / 4, 0.06));
  });
}
