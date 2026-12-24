@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester t,
    String name, {
    required bool grades,
  }) async {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('beam shot');
    if (grades) {
      p.setValue('slab', 'fcu', 30.0);
      p.setValue('slab', 'fy', 400.0);
    }
    final model = hisProject().model;
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    // The app's own theme and its own palette scope. A bare MaterialApp is
    // light, and a light palette on the sheet's dark ground paints text nobody
    // can read: the first run of this shot showed exactly that, and it was the
    // harness, not the screen.
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.dark),
        darkTheme: appTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.dark,
          child: child ?? const SizedBox.shrink(),
        ),
        home: BeamLineScreen(line: model.beamLines.first, model: model),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('beam with the project grades', (t) async {
    await shoot(t, 'beam_grade_360', grades: true);
  });

  testWidgets('the beams list without the project grades', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('beam list shot');
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.dark),
        darkTheme: appTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.dark,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const BeamsScreen(),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/beams_no_grade_360.png'),
    );
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('beam without the project grades', (t) async {
    await shoot(t, 'beam_no_grade_360', grades: false);
    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((x) => x.data ?? '')
        .join(' ');
    expect(texts.contains('grades are not entered'), isTrue, reason: texts);
  });
}
