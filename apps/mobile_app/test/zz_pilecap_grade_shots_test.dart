@Tags(['golden'])
library;

// The pile cap at 360: a cap with no grades in it, and one with the project's.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/pile_cap_screen.dart';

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
    const MaterialApp(debugShowCheckedModeBanner: false, home: PileCapScreen()),
  );
  await t.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    PileCapProject.resetShared();
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('pile cap grades');
  });

  testWidgets('pile cap: no grades', (t) async {
    await _shoot(t, 'pilecap_no_grade_360');
  });

  testWidgets('pile cap: the project grades', (t) async {
    PileCapProject.shared.update(
      const PileCapInput(fcu: 40, fy: 500),
    );
    await _shoot(t, 'pilecap_grade_360');
  });
}
