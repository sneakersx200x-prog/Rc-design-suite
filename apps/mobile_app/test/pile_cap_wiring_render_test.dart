@Tags(['golden'])
library;

// The pile cap screen as it is now: designed from the app's own numbers, on the
// engine, with no workbook anywhere. Three renders - the checks, the cap and
// the inputs the design came from.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/pile_cap_screen.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUp(PileCapProject.resetShared);
  setUpAll(_loadFonts);

  Future<void> pump(WidgetTester t, String tab) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: PileCapScreen(),
      ),
    );
    await t.pumpAndSettle();
    if (tab != 'CHECKS') {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
  }

  testWidgets('pile cap, designed here', (t) async {
    await pump(t, 'CHECKS');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_pilecap_checks.png'),
    );
  });

  testWidgets('pile cap, the cap itself', (t) async {
    await pump(t, 'CAP');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_pilecap_cap.png'),
    );
  });

  testWidgets('pile cap, the inputs the design came from', (t) async {
    await pump(t, 'INPUTS');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_pilecap_inputs.png'),
    );
  });
}
