@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/splash_screen.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/ownership.dart';

Future<void> _fonts() async {
  final icons = File(
    '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons');
    l.addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
  for (final n in ['Manrope', 'NotoSansArabic-Regular']) {
    final f = File('assets/fonts/$n.ttf');
    if (!f.existsSync()) continue;
    final l = FontLoader(n.startsWith('NotoSans') ? 'NotoSansArabic' : n);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

Widget _app(Widget child, Brightness b) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildAstructTheme(b),
  home: child,
);

Future<void> _shots(
  WidgetTester t,
  String name,
  Widget child,
  Brightness b, {
  Size size = const Size(900, 1100),
}) async {
  await _fonts();
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(_app(child, b));
  // The precache has to run outside the fake async zone: inside it the image
  // load never completes, which is why this file hung with 'did not complete'
  // and its four goldens were never re-cut.
  await t.runAsync(() async {
    for (final a in [
      'assets/brand/mark_small.png',
      'assets/brand/mark.png',
      'assets/brand/hero.jpg',
    ]) {
      await precacheImage(
        AssetImage(a),
        t.element(find.byType(Scaffold).first),
      );
    }
  });
  await t.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/zz_$name.png'),
  );
}

void main() {
  testWidgets(
    'home',
    (t) => _shots(t, 'home', const HomePremium(), Brightness.dark),
  );
  testWidgets(
    'about light',
    (t) => _shots(t, 'about_light', const AboutScreen(), Brightness.light),
  );
  testWidgets(
    'about dark',
    (t) => _shots(t, 'about_dark', const AboutScreen(), Brightness.dark),
  );
  testWidgets(
    'splash dark',
    (t) => _shots(t, 'splash_dark', const SplashScreen(), Brightness.dark),
  );
}
