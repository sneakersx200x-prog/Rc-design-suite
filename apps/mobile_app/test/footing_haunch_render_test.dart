import 'dart:io';
import 'dart:typed_data';

// The footing screen's INPUTS tab with the haunch field on it, and the refusal
// that stands until the inputs the design cannot be made without are entered.
//
// These tests used to render against a footing design that appeared with no
// allowable bearing pressure, because the app carried a 250 kPa default from
// table (3-16) - a table the number register refuses. That default is gone, so
// a screen that designs without one is now the defect. The tests were rewritten
// against the refusal, not updated to match the old picture: the golden they
// compared against showed a design that must no longer appear.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

import 'full_project_fixture.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// The project a footings screen needs before it can design anything: the two
/// grades, the cover rule, the loads the design load comes from, and - when the
/// test is about it - the haunch.
///
/// A golden named for the haunch has to reach a page where a haunch is the
/// thing being decided. The old refusal golden was a picture of a page with no
/// footing on it at all: the refusal named the grades, and the haunch never came
/// into it.
Map<String, Map<String, dynamic>> _modules({double? haunchSingle}) => {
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
  'loads': {
    'gConc': 25,
    'finishes': 1.995,
    'plaster': 0.4,
    'partitions': 1,
    'extra': 0,
    'roofFinishes': 2,
    'live': 2,
    'roofLive': 2,
  },
  'footings': {if (haunchSingle != null) 'haunchSingle': haunchSingle},
};

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  setUp(() {
    FootingsProject.resetShared();
    // A soil that carries a load: without an allowable bearing the design
    // refuses and the haunch has nothing to be added to.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
  });
  setUpAll(_loadFonts);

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

  testWidgets(
    'with no inputs entered the screen refuses, and names them',
    tags: 'golden', // the pixel comparison: see dart_test.yaml
    (t) async {
      AppState.instance.project = Project(
        name: 'no-haunch',
        modules: _modules(),
      );
      AppState.instance.revision.value++;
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
      expect(
        find.textContaining(
          'No footing is designed while anything here is missing',
        ),
        findsOneWidget,
      );
      await t.tap(find.text('INPUTS'));
      await t.pumpAndSettle();
      expect(find.text('Haunch mm'), findsOneWidget);
      // The refusal is the most important behaviour on this screen, so it is
      // guarded by a picture and not only by a finder.
      await t.tap(find.text('FOOTINGS'));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/x_footings_refusal.png'),
      );
      AppState.instance.project = null;
    },
  );

  testWidgets('a project with the haunch but no allowable is still refused', (
    t,
  ) async {
    // setUp gives every test an allowable of 250 so a design can appear at all.
    // This test is the one that says what happens without it, so it clears the
    // number the setUp entered rather than assuming it was never there.
    FootingsProject.shared.setAllowableBearing(null);
    AppState.instance.project = Project(
      name: 'haunch',
      modules: _modules(haunchSingle: 450.0),
    );
    AppState.instance.revision.value++;
    await pump(t);
    // The haunch is entered; the allowable is not. A design here would be the
    // 250 kPa default coming back in through the side door.
    expect(find.textContaining('No footing is designed'), findsOneWidget);
    expect(find.textContaining('allowable bearing pressure'), findsWidgets);
    AppState.instance.project = null;
  });

  testWidgets('the allowable is the input that unlocks the design', (t) async {
    // The whole project, not only the footings module: the grades, the cover
    // rule and the loads are inputs the design is sized on, and a project that
    // carries none of them is refused before the allowable is even read. This
    // test is about the allowable being the last key, so every other key is
    // given.
    AppState.instance.project = Project(
      name: 'haunch',
      modules: {
        ..._modules(haunchSingle: 450.0),
        'footings': {'haunchSingle': 450.0},
      },
    );
    AppState.instance.revision.value++;
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t);
    expect(find.textContaining('No footing is designed'), findsNothing);
    expect(find.textContaining('4 footings'), findsWidgets);
    AppState.instance.project = null;
  });
}
