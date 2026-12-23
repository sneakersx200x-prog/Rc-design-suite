@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

/// Render harness for the Columns screen. It pumps the screen directly so the
/// picture carries the page's own padding, in each language and theme.
Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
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
  setUpAll(_loadFonts);
  for (final c in [('ar', 'light'), ('en', 'light'), ('en', 'dark')]) {
    testWidgets('columns ${c.$1} ${c.$2}', (t) async {
      AppState.instance.project = Project(
        name: 'r',
        modules: {
          'app': {'language': c.$1, 'theme': c.$2},
        },
      );
      AppState.instance.revision.value++;
      t.view.physicalSize = const Size(1080, 2600);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(appFrame(const ColumnScreen()));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/zz_columns_${c.$1}_${c.$2}.png'),
      );
    });
  }
}
