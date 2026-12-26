// The region screen, proved where the app opens it: from the menu, with a
// governorate picked, on the numbers the printed tables give.
//
// This file carries no tag on purpose. The screen's renders live in a
// diagnostic test that CI skips, and a screen whose only test is skipped is a
// screen the gate cannot call proven - which is what it said. So this one runs
// in the ordinary suite and asserts the two things the screen exists to do:
// answer a governorate from table (7-1) and table (8-2-b), and refuse by name
// where table (7-1) prints no row.
//
// The wind page's own reading of the same record is asserted here too: it opens
// on the site the governorate holds, which is the wiring the screen is for.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_version.dart';
import 'package:astruct/climate_project.dart';
import 'package:astruct/climate_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

Future<void> _fonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_fonts);
  setUp(() => setBuildStampForTest('v1.0.0 · 1'));
  tearDown(() {
    setBuildStampForTest(null);
    AppState.instance.project = null;
  });

  Project project({String? governorate}) {
    final p = Project(
      name: 'Villa Maadi',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    if (governorate != null) {
      p.modules[kClimateModule] = {
        kClimateInputKey: encodeClimateInput(
          ClimateInput(governorate: governorate),
        ),
      };
    }
    AppState.instance.project = p;
    return p;
  }

  /// The app's own door: the home page, the tile the menu gives the screen.
  Future<void> openFromMenu(WidgetTester tester, {double height = 2600}) async {
    tester.view.physicalSize = Size(1080, height);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        builder: appSheetScope,
        home: const HomePremium(),
      ),
    );
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('home-module-place'));
    await tester.scrollUntilVisible(
      tile,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  testWidgets('the menu opens the region screen, and Cairo answers from the '
      'tables', (tester) async {
    project();
    // Tall enough for the whole sheet to be built at once: the seismic and the
    // temperature rows are the bottom of a long page, and a sheet builds only
    // what is in view.
    await openFromMenu(tester, height: 9000);

    // The screen, opened by the door the app has, not by being handed in.
    expect(find.byType(ClimateScreen), findsOneWidget);
    // The proofread gave the place the word «الموقع» and left «المنطقة» to the
    // zone, so the row this screen is recognised by is «المنطقة الزلزالية».
    expect(find.text('المنطقة الزلزالية'), findsWidgets);

    await tester.tap(find.text('المحافظة'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'القاهرة');
    await tester.pumpAndSettle();
    await tester.tap(find.text('القاهرة').last);
    await tester.pumpAndSettle();

    // Table (7-1) p.7-86 prints 33 m/s for Cairo, and table (8-2-b) p.119 puts
    // Cairo in zone 3, whose a_g is 0.150 g in table (8-2-a) p.116.
    expect(find.textContaining('33 m/s'), findsWidgets);
    expect(find.textContaining('table (7-1)'), findsWidgets);
    expect(find.textContaining('7-86'), findsWidgets);

    expect(find.textContaining('0.150'), findsWidgets);
    expect(find.textContaining('8-2-b'), findsWidgets);
    expect(find.textContaining('5-10'), findsWidgets);

    // And the pick was written into the project, not held in the widget.
    final saved = AppState.instance.project!.modules[kClimateModule];
    expect(saved, isNotNull);
    expect('${saved![kClimateInputKey]}', contains('القاهرة'));
  });

  testWidgets(
    'a governorate table (7-1) prints no row for is refused by name',
    (tester) async {
      project(governorate: 'المنوفية');
      await openFromMenu(tester);

      // The gap said in words: the table, the page, the clause that covers it,
      // and no speed. A blank field would read like a bug; this reads like a
      // table that was read.
      expect(find.textContaining('مفيش سطر'), findsWidgets);
      expect(find.textContaining('7-4-2'), findsWidgets);
      expect(find.textContaining('33 m/s'), findsNothing);
    },
  );

  testWidgets('the wind page opens on the site the governorate holds', (
    tester,
  ) async {
    project(governorate: 'القاهرة');
    tester.view.physicalSize = const Size(360, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The site row the governorate answered: table (7-1)'s Cairo, 33 m/s, on
    // the page that had no site until the place was picked.
    expect(find.textContaining('القاهرة'), findsWidgets);
    expect(find.textContaining('33 m/s'), findsWidgets);
  });
}
