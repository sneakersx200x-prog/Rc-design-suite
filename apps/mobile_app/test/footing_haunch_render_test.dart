library;

// The footing screen's INPUTS tab with the haunch field on it: the one number
// the footing depth cannot be designed without, and the screen had no field for.
//
// The font is loaded from the repo, as in bar_schedule_refused_test: a golden
// that looks for MaterialIcons in an SDK path fails before it measures a pixel.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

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
  setUp(() {
    FootingsProject.resetShared();
    // A soil that carries a load: without an allowable bearing the design
    // refuses and the haunch has nothing to be added to.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
  });
  setUpAll(_loadFonts);

  testWidgets('the haunch field is on the inputs tab', (t) async {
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
    await t.tap(find.text('INPUTS'));
    await t.pumpAndSettle();
    expect(find.text('Haunch mm'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_footings_haunch.png'),
    );
  });

  testWidgets('a project without the haunch is refused, not designed', (
    t,
  ) async {
    AppState.instance.project = Project(name: 'no-haunch', modules: _modules());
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
  });

  testWidgets('a project with the haunch designs', (t) async {
    // The module map directly: the reader looks for a num under this key.
    AppState.instance.project = Project(
      name: 'haunch',
      modules: _modules(haunchSingle: 450.0),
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
    expect(find.textContaining('No footing is designed yet'), findsNothing);
    AppState.instance.project = null;
  });
}
