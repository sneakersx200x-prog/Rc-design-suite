@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monsha/design/home_premium.dart';
import 'package:monsha/design/splash_screen.dart';
import 'package:monsha/design/system/tokens.dart';
import 'package:monsha/ownership.dart';

Future<void> _fonts() async {
  for (final n in ['Manrope', 'NotoSansArabic']) {
    final f = File('assets/fonts/$n.ttf');
    if (!f.existsSync()) continue;
    final l = FontLoader(n);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

Widget _app(Widget child, Brightness b) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(b),
      home: child,
    );

void main() {

  for (final b in [Brightness.light, Brightness.dark]) {
    final tag = b == Brightness.light ? 'light' : 'dark';

    testWidgets('about $tag', (t) async {
      await _fonts();
      t.view.physicalSize = const Size(900, 1100);
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_app(const AboutScreen(), b));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/zz_about_$tag.png'));
    });

    testWidgets('splash $tag', (t) async {
      await _fonts();
      t.view.physicalSize = const Size(900, 1100);
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_app(const SplashScreen(), b));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/zz_splash_$tag.png'));
    });
  }

  testWidgets('home header', (t) async {
    await _fonts();
    t.view.physicalSize = const Size(900, 1100);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_app(const HomePremium(), Brightness.dark));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/zz_home.png'));
  });
}
