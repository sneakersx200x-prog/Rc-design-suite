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

void main() {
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
    expect(find.textContaining('nobody has said'), findsOneWidget);
    expect(find.textContaining('ordinary rule, not that one'), findsOneWidget);

    await t.tap(find.text('seismic'));
    await t.pumpAndSettle();
    // Stated seismic: the number on the row is now explicitly NOT the seismic
    // one, in the stronger colour.
    // The clause's own spacing is computed and printed from the design's bars,
    // and the sentence says the row is not it.
    // The rows now carry the seismic spacing, and the note says so with the
    // numbers: s0, the column it came from, the critical region's reach, and
    // the spacing elsewhere.
    expect(find.textContaining('the rows carry it'), findsOneWidget);
    expect(find.textContaining('s0 = '), findsOneWidget);
    expect(find.textContaining('critical region reaching'), findsOneWidget);
    expect(find.textContaining('15 phi / 100 mm'), findsOneWidget);

    await t.tap(find.text('not seismic'));
    await t.pumpAndSettle();
    expect(find.textContaining('cl 6-8-2-2-3 does not apply'), findsOneWidget);
    AppState.instance.project = null;
  });
}
