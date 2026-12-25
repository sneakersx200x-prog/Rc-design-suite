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

  testWidgets('two cards to a row, each half the page less the gap', (
    tester,
  ) async {
    await open(tester);
    // The page's own padding is 22 a side and the gap between cards is 12.
    final content =
        tester.view.physicalSize.width / tester.view.devicePixelRatio - 44;
    final half = (content - 12) / 2;
    expect(half, closeTo(152, 1e-9));

    for (final id in _ids) {
      final card = find.byKey(ValueKey('home-page-$id'));
      expect(card, findsOneWidget, reason: 'the $id card is on the page');
      expect(
        tester.getSize(card).width,
        closeTo(half, 0.5),
        reason: '$id is half the page less the gap',
      );
    }

    // Two to a row: the cards pair up on the same top edge, and the pair covers
    // the page between them.
    final boxes = [
      for (final id in _ids)
        tester.getRect(find.byKey(ValueKey('home-page-$id'))),
    ];
    final rows = <double, List<Rect>>{};
    for (final b in boxes) {
      rows.putIfAbsent(b.top, () => []).add(b);
    }
    for (final row in rows.values) {
      // Two to a row, and the last row holds one when the count is odd: an
      // eleventh card is a card, not a reason to stop measuring the grid.
      expect(
        row.length,
        lessThanOrEqualTo(2),
        reason: 'a row of ${row.length} cards',
      );
      row.sort((a, b) => a.left.compareTo(b.left));
      expect(row.first.left, closeTo(22, 0.5));
      if (row.length == 2) {
        expect(row[1].left - row[0].right, closeTo(12, 0.5));
        expect(row.last.right, closeTo(content + 22, 0.5));
      }
    }
    expect(
      rows,
      hasLength((_ids.length / 2).ceil()),
      reason: '${_ids.length} cards, two to a row',
    );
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
