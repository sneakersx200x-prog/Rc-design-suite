@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/wall_editor.dart';
import 'package:astruct/walls_screen.dart';

import 'app_frame.dart';

// The editor as it renders, and the walls list with its way in.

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

  final dir = Directory('/downloads').existsSync()
      ? Directory('/downloads')
      : Directory.systemTemp.createTempSync('astruct-shot');

  testWidgets('the wall editor, empty', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            sheetScopeFor(Theme.of(context).brightness, child),
        theme: buildAstructTheme(Brightness.light),
        home: const Scaffold(
          body: Center(child: WallEditorSheet(defaultId: 'W1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WallEditorSheet),
      matchesGoldenFile('${dir.path}/wall_editor.png'),
    );
  });

  testWidgets('the walls list, dragged to its add button', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            sheetScopeFor(Theme.of(context).brightness, child),
        theme: buildAstructTheme(Brightness.dark),
        home: const WallsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WallsScreen),
      matchesGoldenFile('${dir.path}/walls_add_button.png'),
    );
  });
}
