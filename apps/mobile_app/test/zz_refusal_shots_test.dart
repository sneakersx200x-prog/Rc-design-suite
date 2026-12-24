@Tags(['golden'])
library;

// The refusal, drawn at 360. A refusal that appears where a number used to be
// is a visible change, and it has to read as an instruction: the two screens
// whose designs now refuse are rendered with the values the project is missing.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/stairs_project.dart';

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

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    FootingsProject.resetShared();
    StairsProject.resetShared();
  });

  Future<void> shoot(WidgetTester t, Widget screen, String name) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(debugShowCheckedModeBanner: false, home: screen),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('footings: no soil report, no pad', (t) async {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('refusal footings');
    // The grades are there; the bearing pressure is not.
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    await shoot(t, const FootingScreen(), 'refusal_footings_360');
  });

  testWidgets('stairs: no grade, no flight', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('refusal stairs');
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: StairsScreen(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('DESIGN'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/refusal_stairs_360.png'),
    );
  });
}
