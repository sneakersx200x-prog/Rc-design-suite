import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

import 'full_project_fixture.dart';

import 'app_frame.dart';

// The fire period decides whether a beam's cover was checked against a table at
// all. A project that set none is INPUT BLOCKED on every line, and the input
// that fixes it is at the top of the project's own sheet.

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-fire');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  Future<void> saveProject(WidgetTester tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'مدة الحريق',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      // The two grades are the project's, and a line with none is not designed
      // at all: without them every verdict below is a null, not an INPUT
      // BLOCKED about the fire period. 30/420 is his workbook's pair.
      AppState.instance.project!.setValue('slab', 'fcu', 30);
      AppState.instance.project!.setValue('slab', 'fy', 420);
      await AppState.instance.flush();
    });
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'the period is the first thing on the project sheet, and it sets',
    (tester) async {
      await saveProject(tester);
      await open(tester);
      expect(find.text('no fire period set'), findsOneWidget);

      // The chip writes the project on a debounced timer: tap in real time so the
      // write lands and no fake timer is left pending for the test's own end.
      await tester.runAsync(() async {
        await tester.tap(find.text('2 h').first);
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      await tester.pumpAndSettle();

      expect(AppState.instance.project!.value<num>('cover', 'fireHours'), 2);
      expect(find.text('2 h'), findsWidgets);
      expect(find.text('no fire period set'), findsNothing);
      AppState.instance.store.dispose();
    },
  );

  testWidgets('every line is INPUT BLOCKED until the period is set', (
    tester,
  ) async {
    await saveProject(tester);
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    List<BeamVerdictResult> verdicts() => [
      for (final l in m.beamLines)
        beamVerdictOf(
          designBeamLineWithLoads(
            m,
            l,
            columnWidthM: m.columnSideM,
            firePeriodHours: AppState.instance.beamFirePeriodHours,
          )!,
        ),
    ];

    final before = verdicts();
    expect(before, hasLength(m.beamLines.length));
    expect(before.every((v) => v.verdict == BeamVerdict.inputBlocked), isTrue);
    expect(before.first.reason, contains('Model sheet'));

    await tester.runAsync(() async {
      AppState.instance.touch('cover', 'fireHours', 2);
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    final after = verdicts();
    expect(after.every((v) => v.verdict == BeamVerdict.pass), isTrue);
    // ignore: avoid_print
    print(
      'FLIP ${before.length} of ${m.beamLines.length} lines: INPUT BLOCKED -> '
      'PASS when the period is set to 2 h',
    );
    AppState.instance.store.dispose();
  });

  test('with no project the demo keeps the app\'s two hours', () {
    expect(AppState.instance.project, isNull);
    expect(AppState.instance.beamFirePeriodHours, 2);
  });

  testWidgets('the period is the first control on a new project\'s sheet', (
    tester,
  ) async {
    // A project created by the app holds no fire period at all, so every beam
    // is blocked until this row is used. If anyone re-orders the sheet, this
    // test falls.
    await saveProject(tester);
    await open(tester);
    final label = tester.getTopLeft(find.text('FIRE PERIOD')).dy;
    final chip = tester.getTopLeft(find.text('1 h').first).dy;
    expect(chip, greaterThan(label));
    for (var i = 0; i < tester.widgetList(find.byType(TextField)).length; i++) {
      expect(
        tester.getTopLeft(find.byType(TextField).at(i)).dy,
        greaterThan(chip),
        reason: 'no field sits above the fire period',
      );
    }
    for (
      var i = 0;
      i < tester.widgetList(find.byType(TextButton)).length;
      i++
    ) {
      expect(
        tester.getTopLeft(find.byType(TextButton).at(i)).dy,
        greaterThan(chip),
        reason: 'no button sits above the fire period',
      );
    }
    AppState.instance.store.dispose();
  });
}
