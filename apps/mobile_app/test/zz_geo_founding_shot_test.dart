@Tags(['golden'])
library;

// The founding level, at 360, where it is missing: the sentence above the sheet
// and the field itself. A value the project does not hold is a refusal, and a
// refusal has to say which input it is waiting for, in the place he types it.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/geotech_screen.dart';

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

  testWidgets('geotech: soil without a founding level', (t) async {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('founding shot');
    p.setValue('slab', 'fcu', 35.0);
    p.setValue('slab', 'fy', 460.0);
    AppState.instance.touch(
      'geotech',
      'state',
      '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
          '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18},'
          '{"from":6,"to":15,"kind":1,"spt":20,"phi":32,"gamma":19}]}],'
          '"qAll":150}',
    );
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: GeotechScreen(),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/geo_no_founding_360.png'),
    );
    // And the field itself, where he types: the refusal is on the row, not
    // only in a sentence at the top.
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('founding')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/geo_no_founding_field_360.png'),
    );
    await t.pump(const Duration(seconds: 1));
  });
}
