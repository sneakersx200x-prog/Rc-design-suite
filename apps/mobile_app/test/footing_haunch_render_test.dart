// The footing screen's INPUTS tab with the haunch field on it, and the refusal
// that stands until the inputs the design cannot be made without are entered.
//
// These tests used to render against a footing design that appeared with no
// allowable bearing pressure, because the app carried a 250 kPa default from
// table (3-16) - a table the number register refuses. That default is gone, so
// a screen that designs without one is now the defect. The tests were rewritten
// against the refusal, not updated to match the old picture: the golden they
// compared against showed a design that must no longer appear.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

void main() {
  setUp(FootingsProject.resetShared);

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FootingScreen(),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('the haunch field is on the inputs tab', (t) async {
    await pump(t);
    await t.tap(find.text('INPUTS'));
    await t.pumpAndSettle();
    expect(find.text('Haunch mm'), findsOneWidget);
  });

  testWidgets('with no inputs entered the screen refuses, and names them', (
    t,
  ) async {
    AppState.instance.project = Project(name: 'no-haunch', modules: const {});
    AppState.instance.revision.value++;
    await pump(t);
    expect(find.textContaining('No footing is designed yet'), findsOneWidget);
    // The refusal names what is missing rather than saying "not designed".
    expect(find.textContaining('footing haunch thickness'), findsWidgets);
    expect(
      find.textContaining('allowable bearing pressure'),
      findsWidgets,
      reason: 'the allowable has no default: table (3-16) is refused',
    );
    AppState.instance.project = null;
  });

  testWidgets('a project with the haunch but no allowable is still refused', (
    t,
  ) async {
    AppState.instance.project = Project(
      name: 'haunch',
      modules: {
        'footings': {'haunchSingle': 450.0},
      },
    );
    AppState.instance.revision.value++;
    await pump(t);
    // The haunch is entered; the allowable is not. A design here would be the
    // 250 kPa default coming back in through the side door.
    expect(find.textContaining('No footing is designed yet'), findsOneWidget);
    expect(find.textContaining('allowable bearing pressure'), findsWidgets);
    AppState.instance.project = null;
  });

  testWidgets('the allowable is the input that unlocks the design', (t) async {
    AppState.instance.project = Project(
      name: 'haunch',
      modules: {
        'footings': {'haunchSingle': 450.0},
      },
    );
    AppState.instance.revision.value++;
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t);
    expect(find.textContaining('No footing is designed yet'), findsNothing);
    expect(find.textContaining('4 footings'), findsWidgets);
    AppState.instance.project = null;
  });
}
