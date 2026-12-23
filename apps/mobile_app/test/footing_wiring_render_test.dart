@Tags(['golden'])
library;

// The footings screen as it is now: designed from the app's own columns, on the
// engine, with no workbook anywhere. Three renders - the list, the detail of the
// selected footing, and the inputs the design came from.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_screen.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'MaterialIcons': [
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ].firstWhere((p) => File(p).existsSync(), orElse: () => ''),
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUp(FootingsProject.resetShared);
  setUpAll(_loadFonts);

  Future<void> pump(WidgetTester t, String tab) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FootingScreen(),
      ),
    );
    await t.pumpAndSettle();
    if (tab != 'FOOTINGS') {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
  }

  testWidgets('footings, designed here', (t) async {
    await pump(t, 'FOOTINGS');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_footings_list.png'),
    );
  });

  testWidgets('footings, the detail of the selected one', (t) async {
    await pump(t, 'DETAIL');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_footings_detail.png'),
    );
  });

  testWidgets('footings, the inputs the design came from', (t) async {
    await pump(t, 'INPUTS');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_footings_inputs.png'),
    );
  });
}
