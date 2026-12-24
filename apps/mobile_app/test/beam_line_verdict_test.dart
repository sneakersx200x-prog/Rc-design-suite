import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

// The beam line screen says where the line stands, in the same words as the
// beams list. A line that could not be designed must not open on a screen that
// looks like it was, and a question must not look like a pass.

void main() {
  // The project's grades, from his sheet (Inputs C27/C28). The app holds no
  // fallback for f_cu and f_y: a beam designed on grades nobody entered is a
  // design for another building, so a test that wants a designed row enters
  // them here.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 400},
        // The fire period the app transcribes is the two-hour row of table
        // 2-26. Without it the cover is never checked and the screen blocks
        // its inputs instead of passing them, which is a different test.
        'cover': <String, dynamic>{'fireHours': 2},
      },
    );
  });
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
    expect(expected.verdict, BeamVerdict.fail);
    await pumpScreen(tester, m);
    expect(find.text('FAIL'), findsOneWidget);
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

  testWidgets('with no fire period on the project the screen blocks, and says '
      'which input it is missing', (tester) async {
    // There is no fallback for the fire period either: a cover checked against
    // a period nobody entered is a cover for another building. The screen says
    // so and does not pass.
    AppState.instance.project = Project(
      name: 'no fire period',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 400},
      },
    );
    addTearDown(() => AppState.instance.project = null);
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await pumpScreen(tester, m);
    expect(find.text('PASS'), findsNothing);
    expect(
      find.textContaining('no fire period is set on the project'),
      findsWidgets,
    );
  });
}
