import 'dart:async';

import 'app_fonts.dart';

/// Runs before every test file in this directory.
///
/// The app's faces are loaded here rather than in each file's setUpAll, so a
/// golden cannot be rendered in a fallback face whether the file is run alone
/// or beside thirty others.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
