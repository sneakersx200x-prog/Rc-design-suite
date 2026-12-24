@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_fonts.dart';
import 'app_frame.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/stairs_project.dart';
import 'package:astruct/stairs_screen.dart';

void main() {
  setUpAll(loadAppFonts);

  setUp(() async {
    final tmp = await Directory.systemTemp.createTemp('steel');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    final p = await AppState.instance.store.create('steel');
    p.setValue('slab', 'fcu', 25.0);
    p.setValue('slab', 'fy', 400.0);
    p.setValue('model', 'beamWidthM', 0.25);
    AppState.instance.project = p;
    StairsProject.resetShared();
  });

  tearDown(() => AppState.instance.store.dispose());

  testWidgets('steel tab: the landing anchorage at a 250 mm beam', (t) async {
    t.view.physicalSize = const Size(360, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: appSheetScope,
        home: const StairsScreen(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('STEEL'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/zz_stairs_steel_250.png'),
    );
  });

  testWidgets('guide tab: the stair rules', (t) async {
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: appSheetScope,
        home: const StairsScreen(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('GUIDE'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/zz_stairs_guide.png'),
    );
  });
}
