@Tags(['golden'])
library;

// Every screen, both themes, 360 dp. Written to be looked at, not to pass:
// the images land in test/goldens with the rest, so a red one is a diff a
// person can open, not a file only this machine has.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/beams_screen.dart';

import 'package:astruct/app_version.dart';
>>>>>>> c5ac554 (goldens: the release number is the test's, and eight more files leave /downloads)
import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  // The release number is not in the picture: it changes every release, and a
  // golden re-cut every release is a picture nobody reads. zz_release_render
  // is the one guard on the real number.
  setUp(() => setBuildStampForTest('v1.0.0 · 1'));
  tearDown(() => setBuildStampForTest(null));

  setUpAll(_loadFonts);

  final screens = <String, Widget Function()>{
    'home': () => const HomePremium(),
    // The list loads from the platform's filesystem, which the test has none
    // of: handed no seed the screen sits on its spinner and pumpAndSettle never
    // returns. The seed is the empty list the store would have returned.
    'projects': () => const ProjectsScreen(initial: []),
    'plan': () => const PlanScreen(),
    'building': () => const BuildingScreen(),
    'slabs': () => const SlabScreen(),
    'beams': () => const BeamsScreen(),
    'columns': () => const ColumnScreen(),
    'walls': () => const WallsScreen(),
    'footings': () => const FootingScreen(),
    'cap': () => const PileCapScreen(),
    'combined': () => const CombinedFootingScreen(),
  };

  for (final b in [Brightness.dark, Brightness.light]) {
    for (final e in screens.entries) {
      testWidgets('${e.key} ${b.name}', (t) async {
        t.view.physicalSize = const Size(360, 780);
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(b),
            builder: appSheetScope,
            home: e.value(),
          ),
        );
        await t.pumpAndSettle();
        await expectLater(
          find.byType(Scaffold).first,
          matchesGoldenFile('goldens/sweep_${e.key}_${b.name}.png'),
        );
      });
    }
  }
}
