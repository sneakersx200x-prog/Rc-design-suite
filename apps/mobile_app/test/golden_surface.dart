import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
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
