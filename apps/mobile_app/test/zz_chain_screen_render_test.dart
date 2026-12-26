@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/tokens.dart';

/// The scope above the navigator, as the app root installs it. A MaterialApp
/// `home:` wrap sits below the navigator, so a screen pushed as a route would
/// have no palette and the sheet would assert.
Widget _scope(Widget home) => MaterialApp(
  builder: (context, child) => SheetScope(
    palette: SheetPalette.dark,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);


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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-chain');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'chain',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 2,
      storeyHeightM: 3.0,
    );
    for (final k in ['finishes', 'plaster', 'partitions', 'extra']) {
      AppState.instance.setLoad(k, 1.0);
    }
    AppState.instance.setLoad('live', 2.0);
    AppState.instance.setLanguage('ar');
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  testWidgets('the chain screen, storey by storey, in Arabic', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _scope(const LoadChainScreen()),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(LoadChainScreen),
      matchesGoldenFile('goldens/zz_chain_arabic.png'),
    );
  });
}
