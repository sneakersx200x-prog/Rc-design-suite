@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;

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

  Future<void> shoot(
    WidgetTester t,
    String name, {
    required bool grades,
  }) async {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('ld shot');
    enterLoads();
    enterCover();
    if (grades) {
      p.setValue('slab', 'fcu', 40.0);
      p.setValue('slab', 'fy', 400.0);
    }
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
        home: const ScheduleScreen(),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('the bar schedule with the project grades', (t) async {
    await shoot(t, 'ld_grade_360', grades: true);
  });

  testWidgets('the bar schedule without the project grades', (t) async {
    await shoot(t, 'ld_no_grade_360', grades: false);
  });
}
