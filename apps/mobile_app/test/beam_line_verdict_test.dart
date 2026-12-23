import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/building_model.dart';

import 'app_frame.dart';

// The beam line screen says where the line stands, in the same words as the
// beams list. A line that could not be designed must not open on a screen that
// looks like it was, and a question must not look like a pass.

void main() {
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
        ),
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
    final m = BuildingModel(
      xSpans: const [8],
      ySpans: const [8],
      designLoadKnm2: 10,
    );
    final expected = beamVerdictOf(
      designBeamLineWithLoads(
        m,
        m.beamLines.first,
        columnWidthM: m.columnSideM,
      ),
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
}
