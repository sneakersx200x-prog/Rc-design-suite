import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons':
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('slab screen after the beta_p fix', (t) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
      },
    );
    AppState.instance.revision.value++;
    t.view.physicalSize = const Size(1200, 3400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const SlabScreen()));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(SlabScreen),
      matchesGoldenFile('/downloads/slab_after_bp.png'),
    );
  });
}
