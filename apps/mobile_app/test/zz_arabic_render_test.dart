@Tags(['golden'])
library;

// A render of the plan editor in the app's real defaults: Arabic, dark, a
// project with walls on two storeys, the tools, the layers, the plan and the 3D.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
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
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Offset _screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
  return rect.topLeft + vp.toScreen(model);
}

Future<void> _wall(WidgetTester tester, Offset a, Offset b) async {
  await tester.tap(find.text('حيطة'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}


Future<void> _column(WidgetTester tester, Offset at) async {
  await tester.tap(find.text('العمود'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, at));
  await tester.pump();
}

Future<void> _beam(WidgetTester tester, Offset a, Offset b) async {
  await tester.tap(find.text('كمرة'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-ar');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'عمارة سكنية',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 3,
      storeyHeightM: 3.0,
    );
    AppState.instance.setLanguage('ar');
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  testWidgets('the plan editor in Arabic', (tester) async {
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await _settle(tester);
    // A ground floor with a frame on it: three walls, four columns and a beam.
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(6, 0), const Offset(6, 4));
    await _wall(tester, const Offset(0, 4), const Offset(6, 4));
    for (final at in const [
      Offset(0, 0),
      Offset(6, 0),
      Offset(0, 4),
      Offset(6, 4),
    ]) {
      await _column(tester, at);
    }
    await _beam(tester, const Offset(0, 2), const Offset(6, 2));
    // The storey above, with its own wall on the same line as the ground one.
    await tester.tap(find.text('L2'));
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _column(tester, const Offset(6, 0));
    await tester.tap(find.text('L1').first);
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await _settle(tester);
    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_arabic.png'),
    );
  });
}
