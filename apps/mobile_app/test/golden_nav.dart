// The walk a screen shot takes: the app's own start screen, the home behind it,
// and the module tile that opens the screen. Shared by the shot files, which are
// split by element only so each one compiles on its own.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/main.dart';

import 'full_project_fixture.dart';

// Golden renders of the slab screen, produced headlessly by `flutter test`.
//
// The test environment has no display and, by default, no real fonts: text
// would render as boxes. Both a Latin and an Arabic face are loaded here so the
// PNGs show what the phone shows. Surface is a phone: 360 x 800 logical pixels
// at device pixel ratio 3 (1080 x 2400 physical).

/// A bounded settle: advance the clock a fixed number of frames and stop.
///
/// The splash mark turns over every three seconds, so the tree never reaches the
/// still frame `pumpAndSettle` waits for and it throws once the ten-minute
/// virtual clock runs out. Eleven shots in this file died that way and never
/// wrote an image. Nothing here waits for an animation to finish, only for the
/// frames that matter: the splash, and the page transition after it.
Future<void> pumpFrames(
  WidgetTester tester, {
  int frames = 8,
  Duration step = const Duration(milliseconds: 250),
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

/// The app opens on the splash; every screen test starts from the home behind
/// its one action. The splash is advanced by hand until the button is there,
/// because waiting for the tree to go still never returns.
Future<void> pumpHome(WidgetTester tester, {bool design = true}) async {
  // The shot of a screen is a shot of a design, so the project the app opens
  // with holds the inputs the screens compute from. `design: false` is the
  // empty project, and that is the refusal shot.
  if (design) installDesignProject();
  await tester.pumpWidget(const RcDesignSuiteApp());
  // The button is the app's own word for it, which follows the project's
  // language: 'Get started' in English, 'ابدأ' in Arabic. The test picks
  // whichever is on the splash rather than assuming one.
  Finder start() {
    for (final word in ['Start a design', 'Get started', 'ابدأ']) {
      final f = find.textContaining(word);
      if (f.evaluate().isNotEmpty) return f;
    }
    return find.textContaining('Start a design');
  }

  // The start screen holds its drawing before the button arrives, and the wait
  // is real time in the app, so the clock is advanced until the word is there
  // rather than for a count guessed at.
  for (var i = 0; i < 120; i++) {
    await tester.pump(const Duration(milliseconds: 250));
    if (start().evaluate().isNotEmpty) break;
  }
  expect(
    start(),
    findsWidgets,
    reason: 'the start screen never offered its button',
  );
  await tester.tap(start().first);
  await pumpFrames(tester);
}


/// Opens a module from the home at the phone viewport.
///
/// At 360 x 800 the home's tile list runs past the fold: the Columns tile is
/// laid out at y = 1073, a tap at that offset hits nothing, and the shot that
/// followed recorded the home page under a screen's name. So the tile is tapped
/// at the full-page height, where it is on screen and the tap cannot miss, and
/// the viewport is then narrowed to the phone size the shot is about. What is
/// recorded is the phone layout of the screen, which is what the golden is for.
Future<void> openAtPhoneSize(
  WidgetTester tester,
  String label,
  Size phone,
) async {
  tester.view.physicalSize = const Size(1080, 8400);
  await pumpHome(tester);
  final tile = find.textContaining(label).first;
  final rect = tester.getRect(tile);
  expect(
    rect.bottom <= 8400 / 3,
    isTrue,
    reason: 'the "$label" tile sits at $rect, outside the full-page viewport',
  );
  await tester.tap(tile);
  await pumpFrames(tester);
  tester.view.physicalSize = phone;
  await pumpFrames(tester, frames: 6);
}


/// Opens a module from the home, and proves the screen opened.
///
/// With a project loaded the home grows a current-project card above the tile
/// grid, and the grid runs past the shot's height: a tap at the tile's laid-out
/// offset lands on nothing, the app stays on the home, and the shot records the
/// home page under a screen's name. That is how the pile cap shot came out. So
/// the tap happens on a page tall enough to hold every tile, the screen is
/// asserted, and only then is the viewport set to the size the shot is about.
Future<void> openFromHome(
  WidgetTester tester,
  String label,
  Finder screen,
) async {
  final shot = tester.view.physicalSize;
  tester.view.physicalSize = const Size(1080, 8400);
  await pumpFrames(tester, frames: 3);
  await tester.tap(find.textContaining(label).first);
  await pumpFrames(tester);
  expect(
    screen,
    findsWidgets,
    reason: 'the "$label" tile did not open its screen',
  );
  tester.view.physicalSize = shot;
  await pumpFrames(tester, frames: 6);
}


void noop() {}
