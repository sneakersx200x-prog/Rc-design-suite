import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_version.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

// The user's four-card grid remains measurable at 360 logical pixels.

const List<String> _ids = [
  'tools',
  'loads',
  'wind',
  'seismic',
  'slabs',
  'bars',
  'inputs',
  'model',
  'charts',
  'geotech',
  'aggregate',
  'building',
  'combined-footing',
  'ribbed',
];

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
  setUp(() => setBuildStampForTest('v1.0.0 · 1'));
  tearDown(() {
    setBuildStampForTest(null);
    AppState.instance.project = null;
  });

  Future<void> open(WidgetTester tester) async {
    AppState.instance.project = Project(
      name: 'Villa Maadi',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
      },
    );
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        builder: appSheetScope,
        home: const HomePremium(),
      ),
    );
    await tester.pumpAndSettle();
    // The page reads project, modules, tools: the page grid sits under the
    // module cards now, and a lazy list does not build a card far below the
    // fold. The walk scrolls it into the viewport before measuring it - a card
    // that is only off-screen has not failed to render.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-page-tools')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('two cards to a row at 360 logical pixels', (tester) async {
    await open(tester);
    const columns = 2;
    const margin = 14.0;
    const gap = 12.0;
    const content = 360 - 2 * margin;
    final width = (content - (columns - 1) * gap) / columns;
    final boxes = <Rect>[];
    final rows = <double, List<Rect>>{};
    for (final id in _ids) {
      final card = find.byKey(ValueKey('home-page-$id'));
      expect(card, findsOneWidget, reason: id);
      final box = tester.getRect(card);
      boxes.add(box);
      expect(
        box.width,
        greaterThan(120),
        reason: '$id is wide enough for a detail drawing',
      );
      expect(box.width, closeTo(boxes.first.width, 0.5), reason: id);
      rows.putIfAbsent(box.top, () => []).add(box);
    }
    for (final row in rows.values) {
      expect(row.length, lessThanOrEqualTo(columns));
      row.sort((a, b) => a.left.compareTo(b.left));
      expect(row.first.left, closeTo(margin, 0.5));
      expect(360 - row.last.right, closeTo(row.first.left, 0.5));
      for (var i = 1; i < row.length; i++) {
        expect(row[i].left - row[i - 1].right, closeTo(gap, 0.5));
      }
    }
    expect(rows.values.first, hasLength(columns));
    expect(rows, hasLength((_ids.length / columns).ceil()));
  });

  testWidgets('no card title is taller than two lines', (tester) async {
    await open(tester);
    // 15 px Manrope at the card's own height: a line is 22, two lines are 44,
    // and the four-line break this test was written for ("Com bine d foo ting")
    // was 88.
    for (final id in _ids) {
      final card = find.byKey(ValueKey('home-page-$id'));
      final title = find
          .descendant(of: card, matching: find.byType(Text))
          .first;
      final h = tester.getSize(title).height;
      expect(
        h,
        lessThan(50),
        reason: '$id title is $h tall: its words are broken',
      );
    }
  });
}
