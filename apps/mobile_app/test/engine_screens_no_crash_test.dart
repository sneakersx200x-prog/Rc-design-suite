// Every screen that designs something, opened on a project that holds nothing:
// a screen that throws is a refusal nobody can read, and a red error page in
// place of a sentence naming the missing input.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/footing_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/layout_screen.dart';
import 'package:astruct/levels_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/ribbed_screen.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/seismic_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wind_screen.dart';

import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/stairs_project.dart';

import 'app_frame.dart';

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

  // Twenty-seven screens in one process: the project this test opens for each
  // of them is put back afterwards, or the next file in the same run designs
  // on the last screen's state. A test that leaks is a source of the defect it
  // was written to catch.
  tearDown(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    StairsProject.resetShared();
  });

  final screens = <String, Widget Function()>{
    'aggregate': () => const AggregateScreen(),
    'analysis': () => const AnalysisScreen(),
    'building': () => const BuildingScreen(),
    'charts': () => const ChartsScreen(),
    'columns': () => const ColumnScreen(),
    'combined footing': () => const CombinedFootingScreen(),
    'footings': () => const FootingScreen(),
    'frame loads': () => const FrameLoadsScreen(),
    'geotech': () => const GeotechScreen(),
    'inputs': () => const InputsScreen(),
    'layout': () => const LayoutScreen(),
    'levels': () => const LevelsScreen(),
    'loads': () => const LoadsScreen(),
    'pile cap': () => const PileCapScreen(),
    'plan': () => const PlanScreen(),
    'punching': () => const PunchingScreen(),
    'reports': () => const ReportsScreen(),
    'ribbed': () => const RibbedScreen(),
    'schedule': () => const ScheduleScreen(),
    'seismic': () => const SeismicScreen(),
    'slab': () => const SlabScreen(),
    'walls': () => const WallsScreen(),
    'wind': () => const WindScreen(),
    'bar schedules': () => const BarSchedulesScreen(),
    'beams': () => const BeamsScreen(),

    'portal frame': () => const PortalFrameScreen(),
    'stairs': () => const StairsScreen(),
  };

  /// The screens that refuse in words, and the words: the input named where
  /// the reader is standing, not one tab away. portal frame is not in this map
  /// and should be: it designs on its engine's own 30/400 rather than refusing,
  /// which is the next module's job, not a display fix.
  const names = <String, String>{
    'stairs': 'grade',
    'aggregate': 'مش مدخل',
    'analysis': 'No frame is solved',
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} opens on an empty project', (t) async {
      AppState.instance.project = null;
      AppState.instance.startProjectIfNone('sweep ${entry.key}');
      // The state that crashed: the loads and the cover are entered, the
      // grades are not. An empty project refuses before it reaches the frame;
      // this one is far enough in to hit it.
      enterLoads();
      enterCover();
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
          home: entry.value(),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      final ex = t.takeException();
      final want = names[entry.key];
      if (want != null) {
        final texts = t
            .widgetList<Text>(find.byType(Text))
            .map((x) => x.data ?? '')
            .join('\n');
        expect(
          texts.contains(want),
          isTrue,
          reason:
              '${entry.key} has to name the missing input on the tab it '
              'opens on: "$want" is not on the page.',
        );
      }
      expect(
        ex,
        isNull,
        reason:
            '${entry.key} threw on a project that holds nothing. A missing '
            'input is a refusal the screen prints by name, not an exception '
            'that reaches the reader as an error page.',
      );
      await t.pump(const Duration(seconds: 1));
    });
  }
}
