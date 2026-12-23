@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/project_store.dart';

Future<void> _fonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_fonts);
  testWidgets('home, dark, the same frame as the browser run', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      tmp = await Directory.systemTemp.createTemp('diag');
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      AppState.instance.project = null;
      await AppState.instance.ensureLoaded();
      AppState.instance.setLanguage('en');
    });
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.87;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        builder: (context, child) {
          Sheet.follow(Theme.of(context).brightness);
          return child ?? const SizedBox.shrink();
        },
        home: const HomePremium(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('/downloads/diag-home-dark.png'),
    );
  });
}
