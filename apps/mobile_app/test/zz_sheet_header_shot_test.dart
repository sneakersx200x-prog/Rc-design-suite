// Screenshots for the header sweep: every screen that moved to the sheet bar,
// drawn the way the app draws it - the app's own theme, the app's own palette
// scope, a 360 dp phone - so the picture is the screen and not the harness.
//
// Run with --update-goldens to write test/goldens/sheet_*.png.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/ownership.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/settings_screen.dart';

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
    String name,
    Widget screen, {
    Brightness b = Brightness.dark,
  }) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(b),
        darkTheme: appTheme(b),
        themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => palette.SheetScope(
          palette: b == Brightness.dark
              ? palette.SheetPalette.dark
              : palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: screen,
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    // The app's own timers (the notice, the clock) outlive the frame; a test
    // that ends with one pending is a red test for a reason nobody is looking
    // at.
    await t.pump(const Duration(seconds: 1));
  }

  void project() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('sheet header shot');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
  }

  testWidgets('geotech', (t) async {
    project();
    await shoot(t, 'sheet_geotech_360', const GeotechScreen());
  });

  testWidgets('aggregate', (t) async {
    project();
    await shoot(t, 'sheet_aggregate_360', const AggregateScreen());
  });

  testWidgets('analysis', (t) async {
    project();
    await shoot(t, 'sheet_analysis_360', const AnalysisScreen());
  });

  testWidgets('bar schedules', (t) async {
    project();
    await shoot(t, 'sheet_bar_schedules_360', const BarSchedulesScreen());
  });

  testWidgets('inputs', (t) async {
    project();
    await shoot(t, 'sheet_inputs_360', const InputsScreen());
  });

  testWidgets('settings', (t) async {
    project();
    await shoot(t, 'sheet_settings_360', const SettingsScreen());
  });

  testWidgets('about', (t) async {
    project();
    await shoot(t, 'sheet_about_360', const AboutScreen());
  });

  testWidgets('reports', (t) async {
    project();
    await shoot(t, 'sheet_reports_360', const ReportsScreen(initial: []));
  });

  testWidgets('new project', (t) async {
    project();
    await shoot(t, 'sheet_new_project_360', const NewProjectScreen());
  });

  testWidgets('influence', (t) async {
    project();
    await shoot(t, 'sheet_influence_360', const InfluenceScreen());
  });

  testWidgets('influence, the building frame tab', (t) async {
    project();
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
        home: const InfluenceScreen(),
      ),
    );
    await t.pumpAndSettle();
    final tab = find.text('فريم مبنى');
    if (tab.evaluate().isNotEmpty) {
      await t.tap(tab.first);
      await t.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/sheet_influence_frame_360.png'),
    );
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('building', (t) async {
    project();
    final model = hisProject().model;
    await shoot(t, 'sheet_building_360', BuildingScreen(model: model));
  });

  testWidgets('charts', (t) async {
    project();
    final model = hisProject().model;
    await shoot(t, 'sheet_charts_360', ChartsScreen(model: model));
  });

  testWidgets('the sheet in the light theme', (t) async {
    project();
    final screens = {
      'light_geotech': const GeotechScreen(),
      'light_analysis': const AnalysisScreen(),
      'light_bar_schedules': const BarSchedulesScreen(),
      'light_settings': const SettingsScreen(),
      'light_reports': const ReportsScreen(initial: []),
      'light_inputs': const InputsScreen(),
    };
    for (final e in screens.entries) {
      await shoot(t, 'sheet_${e.key}_360', e.value, b: Brightness.light);
    }
  });
}
