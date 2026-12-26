
/// WHY "THE PICTURE IS A CROP" WAS WRONG, AND WHAT TO MEASURE INSTEAD
///
/// For four rounds this file carried the claim that a golden of a widget in a
/// list photographs the viewport and cuts the widget off. It was wrong, and
/// the way it was wrong is the lesson:
///
///   The block was measured at 913 and its golden at 759, and the two numbers
///   were compared as if they described one thing. They did not: 913 is the
///   English, dark block and 759 is the Arabic, light one. Two tests, two
///   languages, two layouts, compared as one measurement.
///
/// Measured in one frame - block height, repaint boundary height and image
/// height, printed from the same pump:
///
///   en/dark   block=913  boundary=913  image=913
///   ar/light  block=760  boundary=760  image=760
///
/// The image is the widget, exactly, in both. There is no crop. The one pixel
/// between the Arabic golden (759) and its render (760) is a real difference in
/// that block's layout, not a photograph of part of it.
///
/// So: measure the widget and the picture in the same pump, in the same test,
/// in the same language. A number from one test compared with a number from
/// another is not evidence, and it cost most of a night.
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The environment a golden is drawn in, in one call, and put back afterwards.
///
/// Four things decide a raster, and a frame that moves because one of them
/// moved is noise: it costs an hour and teaches nothing.
///
///   * the surface and the device pixel ratio - per test, because a phone
///     frame and an A4 page are different sizes on purpose;
///   * the platform - the text engine picks faces and metrics per platform, so
///     the same tree draws differently on linux and on android;
///   * the text scale - a reader's accessibility setting is not part of the
///     design, and it moves every line of a drawing.
///
/// It is a call and not something in `flutter_test_config.dart` because of a
/// measurement: setting `debugDefaultTargetPlatformOverride` there failed
/// `beam_page_render_test`, which draws no golden at all. `flutter_test`
/// verifies after every test that no foundation debug variable was left set
/// (`debugAssertAllFoundationVarsUnset`), and a value set once for the whole
/// file is a value set during every test's teardown check. A pin has to be
/// taken for the test that wants it and released with it, which is what this
/// does through `addTearDown`.
///
/// The faces are loaded for every test by `flutter_test_config.dart`; the
/// renderer is the Flutter the workflow names, 3.50.3, because the masters are
/// cut by the runner (`.github/workflows/record-goldens.yml`), never a laptop.
void goldenSurface(
  WidgetTester tester, {
  required Size size,
  double devicePixelRatio = 1.0,
  TargetPlatform platform = TargetPlatform.linux,
  double textScale = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(tester.view.reset);

  debugDefaultTargetPlatformOverride = platform;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);

  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Photographs the whole widget, not the top of it.
///
/// A golden that takes its height from the caller photographs whatever fits:
/// the tie block is 913 pixels tall and its golden is 759, so eleven lines of a
/// printed note have never been in the picture and no test could say so. The
/// widget knows its own height once it is laid out, so the surface is set from
/// that measurement and the tree is pumped again before the picture is taken.
Future<void> captureWhole(
  WidgetTester tester,
  Finder finder,
  String golden, {
  double? devicePixelRatio,
}) async {
  // A widget inside a scrollable is only painted where the viewport shows it,
  // so it is scrolled into view first: the block is 913 pixels tall and the
  // viewport had it half off the screen, which is what the 760-pixel picture
  // was - the surface was never the clip.
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final size = tester.getSize(finder);
  // The surface keeps the width it had - changing it re-flows the tree and the
  // picture is then of a layout the screen never draws - and grows in height
  // until the whole widget fits.
  final dpr = devicePixelRatio ?? tester.view.devicePixelRatio;
  final width = tester.view.physicalSize.width;
  final needed = size.height * dpr;
  if (needed > tester.view.physicalSize.height) {
    tester.view.physicalSize = Size(width, needed);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }
  await expectLater(finder, matchesGoldenFile(golden));
}
