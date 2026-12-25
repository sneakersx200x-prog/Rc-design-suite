// Every screen the header sweep touched, in both themes, drawn the way the app
// draws them: the app's own theme and the app's own palette scope at 360 dp.
//
// Run with --update-goldens to write test/goldens/all_*.png.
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
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/design/usage_guide_screen.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/influence/influence_guide.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/ownership.dart';
import 'package:astruct/panel_screen.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/settings_screen.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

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

const _wallInput = WallInput(
  t: 200,
  hw: 3000,
  lw: 4000,
  lf: 4000,
  braced: true,
  support: Support.multiple,
  n: 1500,
  m: 150,
  rho: 0.5,
  fcu: 30,
  fy: 360,
  qU: 120,
  exposureClass: 2,
  fireMin: 60,
);

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester t,
    String name,
    Widget screen,
    Brightness b,
  ) async {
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
    await t.pump(const Duration(seconds: 1));
  }

  void project() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('all screens shot');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
  }

  testWidgets('every screen, dark', (t) async {
    project();
    final model = hisProject().model;
    final screens = <String, Widget>{
      'aggregate': const AggregateScreen(),
      'analysis': const AnalysisScreen(),
      'bar_schedules': const BarSchedulesScreen(),
      'beam_line': BeamLineScreen(line: model.beamLines.first, model: model),
      'building': BuildingScreen(model: model),
      'charts': ChartsScreen(model: model),
      'usage_guide': UsageGuideScreen(guide: influenceGuideForTab(0)),
      'frame_actions': const FrameActionsScreen(),
      'frame_loads': const FrameLoadsScreen(),
      'geotech': const GeotechScreen(),
      'influence': const InfluenceScreen(),
      'inputs': const InputsScreen(),
      'load_chain': const LoadChainScreen(),
      'new_project': const NewProjectScreen(),
      'ownership': const AboutScreen(),
      'panel': const PanelScreen(
        inputs: SlabInputs(
          fcu: 30,
          fy: 400,
          cover: 25,
          barDiameter: 12,
          thickness: 140,
        ),
      ),
      'reports': const ReportsScreen(initial: []),
      'settings': const SettingsScreen(),
      'wall_guide': const WallGuideScreen(input: _wallInput),
    };
    for (final e in screens.entries) {
      await shoot(t, 'all_dark_${e.key}', e.value, Brightness.dark);
    }
  });

  testWidgets('every screen, light', (t) async {
    project();
    final model = hisProject().model;
    final screens = <String, Widget>{
      'aggregate': const AggregateScreen(),
      'analysis': const AnalysisScreen(),
      'bar_schedules': const BarSchedulesScreen(),
      'beam_line': BeamLineScreen(line: model.beamLines.first, model: model),
      'building': BuildingScreen(model: model),
      'charts': ChartsScreen(model: model),
      'usage_guide': UsageGuideScreen(guide: influenceGuideForTab(0)),
      'frame_actions': const FrameActionsScreen(),
      'frame_loads': const FrameLoadsScreen(),
      'geotech': const GeotechScreen(),
      'influence': const InfluenceScreen(),
      'inputs': const InputsScreen(),
      'load_chain': const LoadChainScreen(),
      'new_project': const NewProjectScreen(),
      'ownership': const AboutScreen(),
      'panel': const PanelScreen(
        inputs: SlabInputs(
          fcu: 30,
          fy: 400,
          cover: 25,
          barDiameter: 12,
          thickness: 140,
        ),
      ),
      'reports': const ReportsScreen(initial: []),
      'settings': const SettingsScreen(),
      'wall_guide': const WallGuideScreen(input: _wallInput),
    };
    for (final e in screens.entries) {
      await shoot(t, 'all_light_${e.key}', e.value, Brightness.light);
    }
  });
}
