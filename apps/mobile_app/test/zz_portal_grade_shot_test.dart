@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/portal_frame_screen.dart';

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

Future<void> _boot(WidgetTester t, {double? fcu, double? fy}) async {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('portal grade shot');
  if (fcu != null) p.setValue('slab', 'fcu', fcu);
  if (fy != null) p.setValue('slab', 'fy', fy);
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PortalFrameScreen(),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('portal frame without project grades', (t) async {
    await _boot(t);
    await t.scrollUntilVisible(
      find.textContaining('Inputs missing'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/portal_no_grade.png'),
    );
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('portal frame with project grades', (t) async {
    await _boot(t, fcu: 35, fy: 460);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/portal_with_grade.png'),
    );
    await t.pump(const Duration(seconds: 1));
  });
}
