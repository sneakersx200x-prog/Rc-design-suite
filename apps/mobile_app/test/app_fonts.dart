import 'dart:io';

import 'package:flutter/services.dart';

/// The app's own faces, loaded once for every test in this directory.
///
/// A golden that renders before the faces are loaded renders in a fallback
/// face, and a fallback face measures nothing: it produced two wrong numbers
/// (96 and 97 percent on screens that had moved by less than seven) before
/// this existed. [flutter_test_config.dart] runs [loadAppFonts] before any
/// test file's main, so no run can render without them.
bool _loaded = false;

Future<void> loadAppFonts() async {
  if (_loaded) return;
  _loaded = true;

  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var any = false;
    for (final path in paths) {
      final file = File(path);
      if (!file.existsSync()) continue;
      loader.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
      any = true;
    }
    if (any) await loader.load();
  }

  // The seven static weights, not the variable file. A FontLoader given the
  // variable face registers one instance at its default axis, which is the
  // 200 ExtraLight end: every golden in the repo was drawn in a weight the app
  // never uses. The statics carry their own weight, so a 700 style picks 700.
  await load('Manrope', [
    'assets/fonts/Manrope-w200.ttf',
    'assets/fonts/Manrope-w300.ttf',
    'assets/fonts/Manrope-w400.ttf',
    'assets/fonts/Manrope-w500.ttf',
    'assets/fonts/Manrope-w600.ttf',
    'assets/fonts/Manrope-w700.ttf',
    'assets/fonts/Manrope-w800.ttf',
  ]);
  await load('NotoSansArabic', ['assets/fonts/NotoSansArabic-Regular.ttf']);
  // The maths face. Without it every symbol in an equation card is drawn in
  // the test's fallback face, which paints one solid box per glyph: the
  // goldens showed four filled rectangles where q, b, f and gamma belong.
  await load('NotoSansMath', ['assets/fonts/NotoSansMath-Regular.ttf']);
  await load('MaterialIcons', [
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
  ]);
  // The default family a MaterialApp falls back to when a style names none.
  await load('Roboto', [
    'test/fixtures/fonts/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]);
}
