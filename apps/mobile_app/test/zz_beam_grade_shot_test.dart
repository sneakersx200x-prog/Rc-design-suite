@Tags(['golden'])
library;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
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

  Future<void> shoot(WidgetTester t, String name, {required bool grades}) async {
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
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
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

  testWidgets('beam without the project grades', (t) async {
    await shoot(t, 'beam_no_grade_360', grades: false);
    final texts = t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? '').join(' ');
    expect(texts.contains('grades are not entered'), isTrue, reason: texts);
  });
}
