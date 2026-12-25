@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/plan_screen.dart';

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
  setUp(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
    enterSurvey();
    enterCover();
    enterLoads();
  });

  testWidgets('plan tab top', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/plan_tab_top.png'),
    );
  });

  testWidgets('plan tab at the grid', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('THE GRID'),
      300,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/plan_tab_grid.png'),
    );
  });
}
