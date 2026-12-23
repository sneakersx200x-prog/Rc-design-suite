@Tags(['golden'])
library;

// The stairs screen, rendered at phone width in both themes.
//
// The engine is checked cell by cell in stair_engine_test.dart; this is the
// picture, so a screen that overflows or draws white on white is caught before
// he sees it.
//
// Tagged `golden`, like the other rendered screens in this package: the picture
// is produced by the renderer on the machine that made it, and the APK build
// runs a different Flutter patch than the one it was made on. Untagged, this
// file made the APK build depend on pixel equality across two SDKs, and it
// stopped the build while every test that judges the app itself passed.
@Tags(['golden'])
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_fonts.dart';
import 'app_frame.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/stairs_screen.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final b in [Brightness.dark, Brightness.light]) {
    testWidgets('stairs ${b.name}', (t) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme(b),
          builder: appSheetScope,
          home: const StairsScreen(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/stairs_${b.name}.png'),
      );
    });
  }
}
