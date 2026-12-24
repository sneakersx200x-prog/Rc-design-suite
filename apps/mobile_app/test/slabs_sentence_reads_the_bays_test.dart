import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slabs_screen.dart';

import 'app_frame.dart';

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
  tearDown(() => AppState.instance.project = null);
  testWidgets('the slab sentence reads the bays on screen', (t) async {
    final p = Project(name: 'Villa');
    p.setValue('model', 'xSpans', <double>[6.4]);
    p.setValue('model', 'ySpans', <double>[5.3, 5.3]);
    p.setValue('model', 'floors', 7);
    p.setValue('model', 'storeyHeightM', 3.5);
    p.setValue('model', 'storeyHeights', <double>[
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
    ]);
    AppState.instance.project = p;
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, child) => sheetScopeFor(Theme.of(c).brightness, child),
        theme: buildAstructTheme(Brightness.light),
        home: const Scaffold(body: SlabPanelList()),
      ),
    );
    await t.pumpAndSettle();
    final text = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .firstWhere(
          (s) => s.contains('Every bay here is at most'),
          orElse: () => '',
        );

    final plain = text.replaceAll(RegExp(r'[\u2066-\u2069]'), '');
    // Short side first, the way the panel rows print a bay and the way the
    // older slab test holds it: the sentence said 6.4 by 5.3 above a row that
    // said 5.3 x 6.4.
    expect(plain, contains('5.3 by 6.4'));
    expect(plain, contains('1.21'));
    expect(plain, isNot(contains('5.0 by 6.0')));
    expect(plain, isNot(contains('1.20')));
    // The sentence is the assertion; the render was looked at once and is not
    // kept as a golden, because a font change would fail it for no reason.
  });

  testWidgets('both slab sentences quote the live load the project carries', (
    t,
  ) async {
    final p = Project(name: 'Villa');
    p.setValue('model', 'xSpans', <double>[6.4]);
    p.setValue('model', 'ySpans', <double>[5.3, 5.3]);
    p.setValue('model', 'floors', 7);
    p.setValue('model', 'storeyHeightM', 3.5);
    p.setValue('model', 'storeyHeights', <double>[
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
    ]);
    AppState.instance.project = p;
    // The screen designs on the project's own materials and no longer falls
    // back to 30/400/20/10, so a project that has not set them is told so
    // instead of being designed. This test is about the sentence, so it sets
    // them; the fallback rule has its own test in slab_materials_no_default.
    for (final kv in <String, double>{
      'fcu': 30,
      'fy': 400,
      'cover': 20,
      'barDia': 10,
    }.entries) {
      p.setValue('slab', kv.key, kv.value);
    }
    // The clause's limit is 5 kN/m2; his building carries 3. The prose used to
    // say "2", which is the default building's live load and not this one's.
    // The other six loads are entered too: a project with an empty load box has
    // no design load now, and a panel with no design is not a panel with a
    // sentence.
    enterLoads(live: 3.0);
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, child) => sheetScopeFor(Theme.of(c).brightness, child),
        theme: buildAstructTheme(Brightness.light),
        // The opened card is taller than the viewport; the test reads its text,
        // so the page scrolls instead of overflowing.
        home: const Scaffold(
          body: SingleChildScrollView(child: SlabPanelList()),
        ),
      ),
    );
    await t.pumpAndSettle();
    // The review line lives in the panel's own card, opened by tapping the row.
    await t.tap(find.textContaining(' m  ·  ').first);
    await t.pumpAndSettle();
    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => (w.data ?? '').replaceAll(RegExp(r'[\u2066-\u2069]'), ''))
        .toList();
    final top = texts.firstWhere(
      (s) => s.contains('the live load is'),
      orElse: () => '',
    );
    expect(top, contains('the live load is 3.00 kN/m2'));
    final review = texts.firstWhere(
      (s) => s.contains("clause's limit is on the live load"),
      orElse: () => '',
    );
    expect(review, contains("this model's 3.00"));
    expect(top + review, isNot(contains('the live load is 2 kN/m2')));
  });
}
