@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/reports_screen.dart';

// The Reports module: one tap makes the whole set for the project that is open.
Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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

  testWidgets('the reports module', (tester) async {
    final tmp = await Directory.systemTemp.createTemp('astruct-reports-render');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    addTearDown(() {
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore();
      AppState.instance.project = null;
    });

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        builder: (context, child) {
          Sheet.follow(Theme.of(context).brightness);
          return child ?? const SizedBox.shrink();
        },
        home: ReportsScreen(root: tmp),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('/downloads/v1112-reports.png'),
    );
  });
}
