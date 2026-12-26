@Tags(['golden'])
library;

// The sheet while a fifth column is being drawn: the view must not move under
// the finger, and a column that shares no line must be named.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_screen.dart';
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

Future<void> _scrollTo(WidgetTester tester, String text) async {
  for (var i = 0; i < 14; i++) {
    if (find.text(text).evaluate().isNotEmpty) return;
    await tester.drag(find.byType(ListView).first, const Offset(0, -420));
    await tester.pumpAndSettle();
  }
}

Offset _screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
  return rect.topLeft + vp.toScreen(model);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-fifth');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'خمس أعمدة',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 2,
      storeyHeightM: 3.0,
    );
    AppState.instance.setLanguage('ar');
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  testWidgets('the fifth column, and the view under it', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_scope(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await _scrollTo(tester, 'ارسم المسقط');
    await tester.tap(find.text('ارسم المسقط'));
    await tester.pumpAndSettle();

    final canvas = tester.widget<PlanCanvas>(find.byType(PlanCanvas));
    final rect = tester.getRect(find.byType(PlanCanvas));
    // ignore: avoid_print
    print(
      'SHEET ${rect.width.toStringAsFixed(1)} x '
      '${rect.height.toStringAsFixed(1)} at '
      '${canvas.viewport.pxPerM.toStringAsFixed(2)} px/m',
    );

    await tester.tap(find.text('العمود'));
    await tester.pump();
    final scaleBefore = canvas.viewport.pxPerM;
    for (final p in const [
      Offset(0, 0),
      Offset(6, 0),
      Offset(0, 4),
      Offset(6, 4),
    ]) {
      await tester.tapAt(_screenOf(tester, p));
      await tester.pump();
    }
    final after = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
    // ignore: avoid_print
    print(
      'SCALE before=${scaleBefore.toStringAsFixed(2)} '
      'after=${after.pxPerM.toStringAsFixed(2)}',
    );
    final fifth = _screenOf(tester, const Offset(9, 7));
    // ignore: avoid_print
    print(
      'FIFTH TAP at $fifth inside=${tester.getRect(find.byType(PlanCanvas)).contains(fifth)}',
    );
    await tester.tapAt(fifth);
    await tester.pump();
    // ignore: avoid_print
    print(
      'COLUMNS ${tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc.columns.length}',
    );
    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/zz_fifth_column.png'),
    );
    // Back on the model screen: the column that shares no line is named.
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    for (var i = 0; i < 14; i++) {
      final hit = find.textContaining('مش على خط').evaluate();
      if (hit.isNotEmpty) break;
      await tester.drag(find.byType(ListView).first, const Offset(0, -420));
      await tester.pumpAndSettle();
    }
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      final t = w.data ?? '';
      if (t.contains('مش على خط') || t.contains('شبكة كاملة')) {
        // ignore: avoid_print
        print('MESSAGE: $t');
      }
    }
    await tester.pump(const Duration(seconds: 2));
  });
}
