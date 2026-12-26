import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';
import 'schedule_materials_fixture.dart';

// The beam line screen says where the line stands, in the same words as the
// beams list. A line that could not be designed must not open on a screen that
// looks like it was, and a question must not look like a pass.

/// A project that carries the grades and the fire period: the beam is designed
/// and its cover is checked against the table, which is what a verdict needs.
void projectWithFire({double hours = 2}) {
  projectWithMaterials();
  AppState.instance.project!.setValue('cover', 'fireHours', hours);
}

void main() {
  // The grades are the project's: without them the line is not designed, and
  // every screen below would be reading a refusal instead of a verdict.
  setUp(projectWithFire);
  tearDown(() => AppState.instance.project = null);

  Future<void> pumpScreen(WidgetTester tester, BuildingModel m) async {
    tester.view.physicalSize = const Size(360 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        BeamLineScreen(line: m.beamLines.first, model: m),
        brightness: Brightness.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'the strip prints the verdict the check returned, on the screen',
    (tester) async {
      final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
      final expected = beamVerdictOf(
        designBeamLineWithLoads(
          m,
          m.beamLines.first,
          columnWidthM: m.columnSideM,
        )!,
      );
      expect(expected.verdict, BeamVerdict.pass);
      await pumpScreen(tester, m);
      expect(find.text(expected.verdict.en), findsOneWidget);
      expect(find.text(expected.reason), findsOneWidget);
    },
  );

  testWidgets('a line that cannot be designed opens on FAIL, with its reason', (
    tester,
  ) async {
    // An eight metre span under 10 kN/m2: no section fits the headroom.
    final m = BuildingModel(xSpans: const [8], ySpans: const [8]);
    final expected = beamVerdictOf(
      designBeamLineWithLoads(
        m,
        m.beamLines.first,
        columnWidthM: m.columnSideM,
      )!,
    );
    // Not a pass: either nothing fits under the headroom, or the section that
    // does leans on compression steel (cl ٤-٢-١-٢-٤-د), and the screen prints
    // the verdict and the reason it computed.
    expect(expected.verdict, isNot(BeamVerdict.pass));
    await pumpScreen(tester, m);
    expect(find.text(expected.verdict.en), findsOneWidget);
    expect(find.text(expected.reason), findsOneWidget);
  });

  testWidgets('every verdict word has its own strip, REVIEW included', (
    tester,
  ) async {
    for (final v in BeamVerdict.values) {
      await tester.pumpWidget(
        appFrame(
          Scaffold(
            body: BeamVerdictStrip(
              verdict: BeamVerdictResult(v, 'the reason for ${v.en}'),
            ),
          ),
          brightness: Brightness.light,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(v.en), findsOneWidget);
      expect(find.text('the reason for ${v.en}'), findsOneWidget);
    }
  });

  testWidgets('a project set to one hour opens on REVIEW, with its reason', (
    tester,
  ) async {
    // The row the app has transcribed is the two-hour one. A project set to one
    // hour is not passed on a number nobody entered: it is a question, and the
    // question is printed beside the word.
    AppState.instance.project = Project(
      name: 'ساعة واحدة',
      modules: {
        // The grades are the project's, and the beam has none without them:
        // this test is about the fire period, so it enters the rest.
        'slab': {'fcu': 30, 'fy': 400},
        'cover': {'fireHours': 1},
      },
    );
    addTearDown(() => AppState.instance.project = null);
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await pumpScreen(tester, m);

    expect(find.text('REVIEW'), findsOneWidget);
    expect(
      find.textContaining(
        '1 h fire period: only the two-hour row is transcribed',
      ),
      findsOneWidget,
    );
    expect(find.text('PASS'), findsNothing);
  });

  testWidgets('a project with no fire period is blocked, not passed on the '
      'app\'s own two hours', (tester) async {
    // The app's two hours are the app's: beamFirePeriodHours hands them over
    // only while there is no project at all, and a beam with no project has no
    // grades and is not designed. Once the project exists, a fire period it
    // does not state is a value nobody entered, and the strip names it instead
    // of passing the line on the app's transcribed row.
    projectWithMaterials();
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await pumpScreen(tester, m);
    expect(find.text('INPUT BLOCKED'), findsOneWidget);
    expect(
      find.textContaining('no fire period is set on the project'),
      findsOneWidget,
    );
    expect(find.text('PASS'), findsNothing);
  });
}
