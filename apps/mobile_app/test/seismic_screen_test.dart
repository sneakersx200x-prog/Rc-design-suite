import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/seismic_screen.dart';

import 'app_frame.dart';

// The three states the page can be in, each by name, and the numbers the
// chapter's own worked example prints. A screen that shows a base shear from a
// half-entered form, or draws a refusal as an unfinished form, is the defect
// these tests exist for.

void _project({String language = 'ar'}) {
  AppState.instance.project = Project(
    name: 'r',
    modules: {
      'app': {'language': language, 'theme': 'dark'},
    },
  );
  AppState.instance.revision.value++;
}

/// The worked building of the chapter, as the engine's own test states it:
/// Cairo, zone 3, type (1), soil C, six storeys of 3 m, W = 6000 kN. R is
/// 4.25, not the limited grade's 5.0: 6-8-2-1 earns the grade's R from the
/// detailing, and the detailing of 6-8-2-2 is not in the build.
SeismicInput cairo({
  bool? regularInPlan = true,
  bool? regularInElevation = true,
  DuctilityLevel? ductility = DuctilityLevel.limited,
}) => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: ductility,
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
  regularInPlan: regularInPlan,
  regularInElevation: regularInElevation,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

Future<void> pump(WidgetTester tester, {SeismicInput? initial}) async {
  tester.view.physicalSize = const Size(400, 9000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(appFrame(SeismicScreen(initial: initial)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the caveat is above the answer, its sentence one tap behind', (
    tester,
  ) async {
    _project();
    await pump(tester);

    // Above the answer, not at the foot of a scroll nine gates long: the
    // strongest warning on the page cannot be the least reachable thing on it.
    final caveat = tester.getTopLeft(find.byKey(const ValueKey('caveat'))).dy;
    final strip = tester
        .getTopLeft(find.byKey(const ValueKey('answer-strip')))
        .dy;
    expect(caveat, lessThan(strip));

    // The sentence is one tap behind the row, and the row is the flag.
    expect(find.byKey(const ValueKey('caveat-sentence')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('caveat')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('caveat-sentence')), findsOneWidget);
    expect(
      find.text(tr('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN')),
      findsOneWidget,
    );

    // And the foot no longer carries it: one caveat, in the one place it can
    // be read before the numbers are.
    expect(find.byType(NoticeStrip), findsNothing);
  });

  testWidgets('an empty page says it has not been entered, not FAIL', (
    tester,
  ) async {
    _project();
    await pump(tester);

    expect(find.text('لسه مدخلتش'), findsWidgets);
    // The strip is there from the first frame, with a dash where a number is
    // not computed yet, and the base shear is not one of them.
    expect(find.byKey(const ValueKey('answer-strip')), findsOneWidget);
    expect(find.text('302.91'), findsNothing);
    // No verdict word for a form nobody filled.
    expect(find.text('FAIL'), findsNothing);
    expect(find.text('راسب'), findsNothing);
    // And the next question is named with its clause and page.
    expect(find.textContaining('8-4-2-2'), findsWidgets);
  });

  testWidgets('the chapter example computes the printed base shear', (
    tester,
  ) async {
    _project();
    await pump(tester, initial: cairo());

    expect(find.text('محسوب'), findsWidgets);
    // F_b = S_d lambda W with R = 4.25 (6-8-2-1: the grade's R is earned by
    // the detailing, and the detailing of 6-8-2-2 is not in the build), to the
    // first decimal in the strip and the second in the chain.
    expect(find.textContaining('302.9'), findsWidgets);
    expect(find.textContaining('302.91'), findsWidgets);
    // T1 and S_d: the period is the printed example's, S_d carries the new R.
    expect(find.textContaining('0.6554'), findsWidgets);
    expect(find.textContaining('0.050'), findsWidgets);
    // The chain carries the chapter, not only the numbers.
    expect(find.textContaining('8-16'), findsWidgets);
    expect(find.textContaining('p.136'), findsWidgets);
    // The storey table is the printed table.
    expect(find.byKey(const ValueKey('storey-table')), findsOneWidget);
    expect(find.textContaining('86.54'), findsWidgets);
  });

  testWidgets('an irregular building is refused by name, with its clause', (
    tester,
  ) async {
    _project();
    await pump(tester, initial: cairo(regularInPlan: false));

    expect(find.text('الكود بيرفض'), findsWidgets);
    expect(find.textContaining('8-7-3-2-1'), findsWidgets);
    // A refusal is not a form: no base shear is printed beside it.
    expect(find.textContaining('302.9'), findsNothing);
  });

  testWidgets('a frame with no ductility answer asks for it', (tester) async {
    _project();
    await pump(tester, initial: cairo(ductility: null));

    expect(find.text('لسه مدخلتش'), findsWidgets);
    expect(find.textContaining('6-8-2-1'), findsWidgets);
  });

  testWidgets('the page names what it does not do', (tester) async {
    _project();
    await pump(tester, initial: cairo());

    expect(find.text('مش منفّذ'), findsWidgets);
    expect(find.textContaining('8-5'), findsWidgets);
    expect(find.textContaining('8-7-3-3'), findsWidgets);
  });
}
