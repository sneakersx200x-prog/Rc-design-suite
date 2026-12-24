@Tags(['golden'])
library;

// The combined footing at 360: no soil report and no grades, then with them.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/combined_footing_screen.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'MaterialIcons': [
      'test/fixtures/fonts/MaterialIcons-Regular.otf',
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
      home: CombinedFootingScreen(),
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
  setUp(() {
    CombinedFootingProject.resetShared();
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('combined values');
  });

  testWidgets('combined footing: no soil report, no grades', (t) async {
    await _shoot(t, 'combined_no_values_360');
  });

  testWidgets('combined footing: the soil report and the grades', (t) async {
    CombinedFootingProject.shared.update(
      const CombinedFootingInput(qAllKnm2: 150, fcu: 40, fy: 500),
    );
    await _shoot(t, 'combined_values_360');
  });

  testWidgets('combined footing: the inputs card says whose numbers they are',
      (t) async {
    CombinedFootingProject.shared.update(
      const CombinedFootingInput(qAllKnm2: 150, fcu: 40, fy: 500),
    );
    t.view.physicalSize = const Size(360, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: CombinedFootingScreen(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('INPUTS'));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).first, const Offset(0, -600));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/combined_inputs_360.png'),
    );
  });
}
