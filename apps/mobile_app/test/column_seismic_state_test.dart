// cl 6-8-2-2-3 and 6-8-2-2-1 need to know whether the columns are in a seismic
// frame, and the app had no way to say. Three states, and the third is the
// default: not stated is not "not seismic" - one is nobody having answered,
// the other is an answer.
//
// One answer, three rules waiting on it: the confinement of 6-8-2-2-3, the
// strong-column weak-beam moment check, and the top steel a footing needs over
// a column that can reverse into tension (6-7-5-1-3). The confinement is the
// one implemented far enough to read the state, so it is the one tested here.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  setUp(FootingsProject.resetShared);

  test(
    'the column seismic state is three states, and absent is not gravity',
    () {
      AppState.instance.project = Project(
        name: 'c',
        modules: <String, Map<String, dynamic>>{},
      );
      expect(AppState.instance.columnSeismicState, 'not stated');
      expect(AppState.instance.columnSeismic, isNull);

      AppState.instance.setColumnSeismic('seismic');
      expect(AppState.instance.columnSeismicState, 'seismic');
      expect(AppState.instance.columnSeismic, isTrue);

      AppState.instance.setColumnSeismic('gravity');
      expect(AppState.instance.columnSeismicState, 'gravity');
      expect(AppState.instance.columnSeismic, isFalse);
      AppState.instance.project = null;
    },
  );

  testWidgets('the card says which case the stirrup spacing is in', (t) async {
    AppState.instance.project = Project(
      name: 'c',
      modules: <String, Map<String, dynamic>>{},
    );
    AppState.instance.revision.value++;
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ColumnScreen(),
      ),
    );
    await t.pumpAndSettle();

    // Nobody has said: the note says so, and says what the number is.
    expect(
      find.textContaining('Nobody has said whether these columns'),
      findsOneWidget,
    );
    expect(
      find.textContaining('ordinary stirrup spacing is the rule on these rows'),
      findsOneWidget,
    );

    await t.tap(find.text('seismic'));
    await t.pumpAndSettle();
    // Stated seismic: the number on the row is now explicitly NOT the seismic
    // one, in the stronger colour.
    // The clause's own spacing is computed and printed from the design's bars,
    // and the sentence says the row is not it.
    // This project has no column in it, so there is no tie to put s0 on and
    // no row to print it on. The card used to answer that with "the seismic
    // confinement is not implemented", which was false: it is implemented, in
    // column_engine.dart, and the numbers it produces are held to the clause
    // in column_seismic_s0_test.dart. The sentence now names the real reason.
    // The note now names the real gap: the state is stated and the grade is
    // not, so the rows carry s0 and no clause is picked for them.
    expect(
      find.textContaining('the frame ductility grade is not stated'),
      findsOneWidget,
    );
    expect(find.textContaining('not implemented'), findsNothing);
    // And with nothing designed, nothing is claimed about the rows.
    expect(find.textContaining('the rows carry it'), findsNothing);

    await t.tap(find.text('not seismic'));
    await t.pumpAndSettle();
    expect(find.textContaining('cl 6-8-2-2-3 does not apply'), findsOneWidget);
    AppState.instance.project = null;
  });
}
