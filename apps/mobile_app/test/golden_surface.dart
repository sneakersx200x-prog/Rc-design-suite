
/// WHY A GOLDEN OF A WIDGET IN A LIST IS NOT A PICTURE OF THE WIDGET
///
/// The tie block measures 913 pixels tall at one moment and 760 at another,
/// because it lives in a lazy list: its height depends on what the viewport
/// has built. `matchesGoldenFile` on that widget photographs the nearest
/// repaint boundary, which is the viewport, so the frame is the part of the
/// block the viewport happened to show - and nothing says so, because the
/// block never measured its full self.
///
/// Measured, three ways, on that one block: surface from `getSize` at dpr 1
/// gave 320x760; at the test's dpr it re-flowed to 240x1161; keeping the width
/// and growing the height gave 320x760 again, because the block measured 760
/// that time. A surface set from a measurement is a measurement of the wrong
/// thing.
///
/// The way out is to make the widget its own repaint boundary before the
/// picture (`RenderRepaintBoundary.toImage` on it), so the frame is the layer
/// the widget painted rather than the slice of viewport it occupied. Until a
/// golden does that, assume any golden of a widget inside a scrollable is a
/// crop, and check its height against the widget's.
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
