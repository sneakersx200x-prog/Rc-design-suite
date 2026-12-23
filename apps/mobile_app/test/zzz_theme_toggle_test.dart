@Tags(['golden'])
library;

// The theme toggle, proved rather than asserted.
//
// He asked for the white theme to change across the whole app the moment he
// taps. A screen that resolves its colours once looks right in whichever theme
// it was first built in, so one picture cannot show the fault. This renders
// every screen on both sides of a real theme change in the same run and fails
// when the pixels do not move, and when coming back does not restore them.
//
// The frames are captured with the framework's own golden writer rather than
// by hand: RenderRepaintBoundary.toImage never completes under the test's fake
// clock, and a capture that hangs is worse than no capture at all.

import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_fonts.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/beams_screen.dart';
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

import 'app_frame.dart';

// The pictures live beside the test, not in the attachments folder: that folder
// changes with every message, so a test that reads from it passes on one
// machine and cannot find its reference on the build server.
// Two bases on purpose: matchesGoldenFile resolves a relative path against the
// test file's own folder, and File() resolves it against the package root. The
// pictures are one folder, reached from each by the path that base needs.
const _goldenDir = 'goldens/theme_toggle';
const _fileDir = 'test/goldens/theme_toggle';

final _screens = <String, Widget Function()>{
  'home': () => const HomePremium(),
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

/// Settle the screen's own asynchronous work before anything is captured.
///
/// Two things land after the first frame and neither is the theme's: an Image
/// widget paints nothing until its stream resolves, and a screen that reads the
/// store finishes that read on a later turn. A capture taken before them
/// differs from the next one - on the home screen it was an 18 by 19 pixel
/// patch at the wordmark, which read as a palette that does not come back, and
/// on the projects screen a note that appears once the list has failed to read.
/// pumpAndSettle does not run a real event loop, so the decode and the store
/// read never finish under it. Each round gives them a real turn and then draws
/// the frame that follows, so every capture is of a finished screen and a
/// difference between two captures is a difference in the palette.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pumpAndSettle();
  }
}

Future<String> _render(
  WidgetTester t,
  Widget screen,
  Brightness b,
  String name, {
  String tag = '',
}) async {
  // The third pass writes its own file: reading the first pass's path after
  // the third render would compare the third render with itself and pass.
  final path = '$_goldenDir/toggle_${name}_${b.name}$tag.png';
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(b),
      builder: appSheetScope,
      home: screen,
    ),
  );
  await _settle(t);
  await expectLater(find.byType(Scaffold).first, matchesGoldenFile(path));
  return path;
}

void main() {
  setUpAll(loadAppFonts);

  for (final entry in _screens.entries) {
    testWidgets('${entry.key} follows the theme toggle', (t) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      AppState.instance.revision.value++;

      final dark = await _render(t, entry.value(), Brightness.dark, entry.key);
      final light = await _render(
        t,
        entry.value(),
        Brightness.light,
        entry.key,
      );
      final again = await _render(
        t,
        entry.value(),
        Brightness.dark,
        entry.key,
        tag: '_again',
      );

      // The render returns the golden path it wrote; File reads from the
      // package root, so the same file is named from there.
      String onDisk(String p) => p.replaceFirst(_goldenDir, _fileDir);
      final darkBytes = File(onDisk(dark)).readAsBytesSync();
      final lightBytes = File(onDisk(light)).readAsBytesSync();
      final againBytes = File(onDisk(again)).readAsBytesSync();

      expect(
        darkBytes,
        isNot(equals(lightBytes)),
        reason:
            '${entry.key}: the light theme painted the same pixels as the dark '
            'one, so something on this screen holds a colour it resolved '
            'earlier',
      );
      expect(
        againBytes,
        equals(darkBytes),
        reason:
            '${entry.key}: coming back to the dark theme did not restore the '
            'dark pixels, so the screen keeps state across a theme change',
      );
    });
  }
}
