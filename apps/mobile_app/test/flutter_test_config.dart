import 'dart:async';

import 'app_fonts.dart';

/// Runs before every test file in this directory.
///
/// The golden environment does NOT belong here, and this file is where that
/// was learned. Setting `debugDefaultTargetPlatformOverride` in
/// `testExecutable` failed `beam_page_render_test`, a test that draws no
/// golden at all, with:
///
///   The value of a foundation debug variable was changed by the test.
///   #0  debugAssertAllFoundationVarsUnset (foundation/debug.dart)
///   #2  TestWidgetsFlutterBinding._verifyInvariants (flutter_test/binding.dart)
///
/// `flutter_test` verifies after every test that no foundation debug variable
/// was left set, so a value assigned once here is set during every test's
/// teardown check in the file. The pin is `test/golden_surface.dart`, taken by
/// the test that wants it and released with it through `addTearDown`.
///
/// The app's faces are loaded here rather than in each file's setUpAll, so a
/// golden cannot be rendered in a fallback face whether the file is run alone
/// or beside thirty others.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
