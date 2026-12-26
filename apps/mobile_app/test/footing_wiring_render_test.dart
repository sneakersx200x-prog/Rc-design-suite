// The footings screen as it is now: designed from the app's own columns, on the
// engine, with no workbook anywhere.
//
// The three renders this file used to compare against were captured when the
// screen designed on a 250 kPa allowable that nobody had entered - table (3-16),
// which the number register refuses. The default is gone, so those pictures
// showed a design that must no longer appear. What is asserted now is the
// behaviour: the refusal while an input is missing, and the design once it is
// entered.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

/// The project a design is sized on: the two grades, the cover rule and the
/// loads. Without them the screen refuses before it reads the allowable, and a
/// test about the allowable unlocking the design would be measuring the wrong
/// refusal.
Project _project() => Project(
  name: 'wiring',
  modules: {
    'slab': {'fcu': 30, 'fy': 400},
    'cover': {
      'slab': 20,
      'beam': 25,
      'column': 25,
      'footing': 40,
      'slabThickness': 140,
      'columnLeast': 400,
      'fireHours': 2,
      'exposure': 'carbonation',
      'aggregate': 'carbonate',
      'aggregateSize': 20,
    },
    'loads': {'gConc': 25, 'qLive': 2.0, 'qDead': 1.5, 'floors': 5},
    // The haunch is a design input of its own: the engine refuses without it
    // rather than assuming a thickness nobody entered.
    'footings': {'haunchSingle': 400.0},
  },
);

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  setUp(() {
    FootingsProject.resetShared();
    // The founding depth is on the drawings and the design is sized on it, so it
    // is entered here; the allowable is what each test decides about.
    FootingsProject.shared.setFoundingDepth(1.5);
    AppState.instance.project = _project();
    AppState.instance.revision.value++;
  });
  tearDown(() => AppState.instance.project = null);

  Future<void> pump(WidgetTester t, String tab) async {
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
    if (tab != 'FOOTINGS') {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
  }

  testWidgets('footings, refused until the allowable is entered', (t) async {
    await pump(t, 'FOOTINGS');
    expect(find.textContaining('No footing is designed'), findsOneWidget);
    expect(find.textContaining('allowable bearing pressure'), findsWidgets);
  });

  testWidgets('footings, designed once the allowable is entered', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'FOOTINGS');
    expect(find.textContaining('No footing is designed'), findsNothing);
    // The four columns of the starter project, each with a size and a pressure.
    expect(find.textContaining('m   ·   t '), findsWidgets);
  });

  testWidgets('footings, the detail of the selected one', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'DETAIL');
    expect(find.textContaining('No footing is designed'), findsNothing);
  });

  testWidgets('footings, the inputs the design came from', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'INPUTS');
    expect(find.text('Haunch mm'), findsOneWidget);
  });
}
