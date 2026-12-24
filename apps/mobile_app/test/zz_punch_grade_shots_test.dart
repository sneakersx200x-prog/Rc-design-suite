@Tags(['golden'])
library;

// The punching screen at 360, twice: a project that has not entered f_cu, and
// one that has. The refusal has to read as an instruction where the capacity
// used to be.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/punching_screen.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'MaterialIcons': [
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ].firstWhere((p) => File(p).existsSync(), orElse: () => ''),
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

Future<void> _shoot(WidgetTester t, String name) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PunchingScreen(),
    ),
  );
  await t.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('punching: no grade in the project', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('punch no grade');
    await _shoot(t, 'punch_no_grade_360');
  });

  testWidgets('punching: the project grade is on the block', (t) async {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('punch grade');
    p.setValue('slab', 'fcu', 40.0);
    p.setValue('slab', 'fy', 500.0);
    await _shoot(t, 'punch_grade_360');
  });
}
