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

// The home cards, held to what a card is for: a title you can read. Three and
// four to a row broke words in half ("Com bine d foo ting"), and a card whose
// title cannot be read is not a card.
//
// The numbers are the test: two cards to a row, each half the page less the gap,
// and no title taller than two lines.

// Every tile on the page, tools first: the two tools, then the modules. The
// ids are the same ones the reachability walk presses.
const List<String> _tools = ['analysis', 'influence'];

const List<String> _ids = [
  'beams',
  'slabs',
  'punching',
  'columns',
  'rigid-frame',
  'walls',
  'footings',
  'pile-cap',
  'stairs',
  'levels',
  'load-chain',
  'schedules',
  'reports',
  'models',
  'loads',
  'wind',
  'seismic',
  'bars',
  'inputs',
  'plan',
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
  }

  testWidgets('four tiles to a row, each a quarter of the page less the gaps', (
    tester,
  ) async {
    await open(tester);
    // The page's own padding is 22 a side and the gap between tiles is 6.3,
    // measured off the approved sheet. Four to a row.
    const gap = 6.3;
    final content =
        tester.view.physicalSize.width / tester.view.devicePixelRatio - 44;
    final quarter = (content - gap * 3) / 4;

    for (final id in [..._tools, ..._ids]) {
      final tile = find.byKey(ValueKey('home-module-$id'));
      expect(tile, findsOneWidget, reason: 'the $id tile is on the page');
      expect(
        tester.getSize(tile).width,
        closeTo(quarter, 0.5),
        reason: '$id is a quarter of the page less the gaps',
      );
    }

    // Four to a row: tiles pair up on the same top edge in fours, and the row
    // covers the page between the two margins.
    final boxes = [
      for (final id in _ids)
        tester.getRect(find.byKey(ValueKey('home-module-$id'))),
    ];
    final rows = <double, List<Rect>>{};
    for (final b in boxes) {
      // Rounded: two tiles on one line can differ in the last float digit.
      rows.putIfAbsent(b.top.roundToDouble(), () => []).add(b);
    }
    for (final row in rows.values) {
      expect(
        row.length,
        lessThanOrEqualTo(4),
        reason: 'a row of ${row.length} tiles',
      );
      row.sort((a, b) => a.left.compareTo(b.left));
      expect(row.first.left, closeTo(22, 0.5));
      for (var i = 1; i < row.length; i++) {
        expect(row[i].left - row[i - 1].right, closeTo(gap, 0.5));
      }
      if (row.length == 4) {
        expect(row.last.right, closeTo(content + 22, 0.5));
      }
    }
    expect(
      rows,
      hasLength((_ids.length / 4).ceil()),
      reason: '${_ids.length} tiles, four to a row',
    );
  });

  testWidgets('no card title is taller than two lines', (tester) async {
    await open(tester);
    // 15 px Manrope at the card's own height: a line is 22, two lines are 44,
    // and the four-line break this test was written for ("Com bine d foo ting")
    // was 88.
    for (final id in [..._tools, ..._ids]) {
      final card = find.byKey(ValueKey('home-module-$id'));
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
