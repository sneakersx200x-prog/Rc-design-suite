// The modules page, and the bar it is opened from, shot in both themes.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/dashboard_screen.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/materials/quantity_board.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/plan_editor/plan_doc.dart';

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

  Future<void> pump(WidgetTester t, Widget home, Brightness b) async {
    t.view.physicalSize = const Size(360, 900);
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
        home: home,
      ),
    );
    await t.pumpAndSettle();
  }

  Widget dashboard() => DashboardScreen(
    concreteM3: 41.2,
    steelKg: 3860,
    formworkM2: 210,
    footings: 12,
    checks: [],
    board: QuantityBoard.of(
      materials: projectMaterialsFor(
        project: null,
        rcConcreteM3: 289.5,
        pileCapM3: 62.7,
        perimeterM: 54,
        planAreaM2: 180,
        floors: 5,
        beamSoffitAreaM2: 432.2,
      ),
      concreteM3: 362.8,
      steelKg: 3860,
      builtAreaM2: 180 * 5,
    ),
    plan: PlanDoc.empty,
    projectLabel: 'Riverside',
    floors: 4,
    widthM: 12.4,
    depthM: 9.1,
    steelByElement: {},
    concreteByElement: {},
  );

  Future<void> shot(WidgetTester t, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('modules dark', (t) async {
    await pump(t, const ModulesPage(), Brightness.dark);
    await shot(t, 'modules_dark');
  });

  testWidgets('modules light', (t) async {
    await pump(t, const ModulesPage(), Brightness.light);
    await shot(t, 'modules_light');
  });

  testWidgets('modules with the drawer open', (t) async {
    await pump(t, const ModulesPage(), Brightness.dark);
    await t.tap(find.byKey(const ValueKey('modules-menu')));
    await t.pumpAndSettle();
    await shot(t, 'modules_drawer_dark');
  });

  testWidgets('modules with the drawer open, light', (t) async {
    await pump(t, const ModulesPage(), Brightness.light);
    await t.tap(find.byKey(const ValueKey('modules-menu')));
    await t.pumpAndSettle();
    await shot(t, 'modules_drawer_light');
  });

  testWidgets('bottom bar dark', (t) async {
    await pump(t, dashboard(), Brightness.dark);
    await shot(t, 'bar_dark');
  });

  testWidgets('bottom bar light', (t) async {
    await pump(t, dashboard(), Brightness.light);
    await shot(t, 'bar_light');
  });
}
