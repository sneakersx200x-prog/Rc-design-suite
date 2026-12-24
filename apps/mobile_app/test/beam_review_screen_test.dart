import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

// A beam carrying torsion the engine could not design used to print "0 legs at
// 0 mm" in the stirrup row, which reads as a design. The engine now answers
// with a review, and this test is the screen's half of it: the block is on the
// page, above the numbers, and the stirrup row carries no number at all.

Future<void> _pump(WidgetTester tester, {required double torsionKNm}) async {
  AppState.instance.project = Project(
    name: 'review',
    modules: {
      'app': {'language': 'en', 'theme': 'dark'},
      // The grades are the project's, and this page designs a beam: without
      // them it refuses before the review it is here to show.
      'slab': {'fcu': 30, 'fy': 400},
    },
  );
  tester.view.physicalSize = const Size(1080, 9000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  final model = BuildingModel();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      builder: appSheetScope,
      home: BeamLineScreen(
        line: model.beamLines.first,
        model: model,
        // The type is not named, so the torsion engine refuses rather than
        // assuming one. That refusal is the review.
        torsionKNm: torsionKNm,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<String> _texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? '')
    .where((s) => s.isNotEmpty)
    .toList();

void main() {
  testWidgets('a beam with torsion the engine cannot design says so', (
    tester,
  ) async {
    await _pump(tester, torsionKNm: 20);

    expect(
      find.byKey(const Key('beam-review')),
      findsOneWidget,
      reason:
          'the engine answered with a review, so the block must be on the page',
    );
    expect(
      find.textContaining('torsion: the beam carries 20.0 kNm'),
      findsOneWidget,
      reason:
          'the block prints the engine\'s own sentence, with the torque in it',
    );

    // Above the results, not under them: the reader meets the refusal first.
    final blockY = tester.getTopLeft(find.byKey(const Key('beam-review'))).dy;
    final designY = tester.getTopLeft(find.text('DESIGN')).dy;
    expect(
      blockY,
      lessThan(designY),
      reason: 'the review must be read before the numbers it is about',
    );
  });

  testWidgets('the stirrup row prints no number when the row is reviewed', (
    tester,
  ) async {
    await _pump(tester, torsionKNm: 20);

    final texts = _texts(tester);
    expect(
      texts.where((s) => RegExp(r'legs T\d+ at 0 mm').hasMatch(s)),
      isEmpty,
      reason: 'a zero stirrup is not a design and must not be printed as one',
    );
    expect(
      texts.where((s) => s.contains('not a design: the review above says why')),
      isNotEmpty,
      reason:
          'the row says why it has no number instead of printing a fallback',
    );
  });

  testWidgets('a review that is not about the links leaves them printed', (
    tester,
  ) async {
    await _pump(tester, torsionKNm: 0);

    // A T beam is reviewed for the flange conditions of cl 6-3-1-9, which say
    // nothing about the shear steel: the stirrup design is still a design and
    // suppressing it would be a different, and wrong, claim.
    final texts = _texts(tester);
    expect(
      texts.where((s) => RegExp(r'legs T\d+ at \d+ mm').hasMatch(s)),
      isNotEmpty,
      reason: 'a flange review does not make the shear design disappear',
    );
  });
}
