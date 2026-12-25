// The tools section, held to the four things he asked of it: it is reachable
// from the home page, every entry opens the screen it names, every entry says
// where its numbers come from, and the page reads in both languages and both
// themes.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/tools_screen.dart';

import 'package:astruct/design/module_nav.dart';

import 'app_frame.dart';

/// The shelf is the catalogue's tools group, minus the four entries that are
/// not tools: the page itself, the projects, the settings and the about. That
/// is the rule, so the test reads it from the catalogue rather than naming the
/// cards here: a list of three passes today and is wrong the day a fourth tool
/// arrives, and a count of twelve is the same mistake with a different number.
const _notTools = {'tools', 'projects', 'settings', 'about'};

List<NavEntry> _shelf() => [
  for (final e in kNavCatalogue)
    if (e.group == NavGroup.tools && !_notTools.contains(e.id)) e,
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

  setUp(() {
    AppState.instance.project = Project(
      name: 'Villa Maadi',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
      },
    );
    // The screens behind the section read the project, so the project has the
    // values every one of them needs. A test that opened them on an empty
    // project would be testing the refusal, not the door.
    enterSurvey();
    enterCover();
    enterLoads();
  });

  tearDown(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
  });

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(home));
    await tester.pumpAndSettle();
  }

  /// The doors: every key of the form `tools-<id>`, and not the source line's
  /// own `tools-source-<id>` key underneath it.
  Finder cards() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('tools-') &&
        !(w.key as ValueKey<String>).value.startsWith('tools-source-') &&
        !(w.key as ValueKey<String>).value.startsWith('tools-link-'),
  );

  testWidgets('the section is reachable from the home page', (tester) async {
    await open(tester, const HomePremium());
    final card = find.byKey(const ValueKey('home-page-tools'));
    // The page reads project, modules, tools: the section's tile sits under
    // thirty-four module cards now, so the walk scrolls to it.
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(ToolsScreen), findsOneWidget);
  });

  testWidgets('the bar at the foot of the home page opens it too', (
    tester,
  ) async {
    await open(tester, const HomePremium());
    // The bar item that was inert until the section existed: it is a door now.
    // The bar at the foot of the page, by its own key: the page also carries a
    // "Tools" tile further down, and a tap found by its text could land on
    // either.
    final bar = find.byKey(const ValueKey('bar-tools'));
    expect(bar, findsOneWidget);
    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(find.byType(ToolsScreen), findsOneWidget);
  });

  testWidgets('every tool in the catalogue has a card, in the catalogue order', (
    tester,
  ) async {
    await open(tester, const ToolsScreen());
    final shelf = _shelf();
    expect(shelf, isNotEmpty);
    expect(cards(), findsNWidgets(shelf.length));

    // The order is the catalogue's, read off the page as it is drawn: the keys
    // in the tree, top to bottom, are the shelf's ids in the catalogue order.
    final drawn = [
      for (final w in cards().evaluate())
        (w.widget.key as ValueKey<String>).value.replaceFirst('tools-', ''),
    ];
    expect(drawn, [for (final e in shelf) e.id]);
  });

  testWidgets('every card opens a screen of its own', (tester) async {
    await open(tester, const ToolsScreen());
    for (final entry in _shelf()) {
      // A card is a door: the catalogue says which screen, and a row with no
      // screen would not be a card at all.
      expect(entry.builder, isNotNull, reason: '${entry.id} has no screen');
      final card = find.byKey(ValueKey('tools-${entry.id}'));
      expect(card, findsOneWidget, reason: 'no card for ${entry.id}');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      // Two frames, not pumpAndSettle: a screen with a running animation of
      // its own never settles, and the question here is whether a door opened,
      // not whether the screen behind it stopped moving.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // A door was pushed: the navigator can go back, and the shelf is behind
      // the route it opened rather than gone from the app.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(
        navigator.canPop(),
        isTrue,
        reason: 'tools-${entry.id} pushed nothing',
      );
      expect(
        find.byType(ToolsScreen, skipOffstage: false),
        findsOneWidget,
        reason: 'tools-${entry.id} replaced the shelf instead of opening on it',
      );
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ToolsScreen), findsOneWidget);
    }
  });

  testWidgets('straining actions is a card, not a row inside another card', (
    tester,
  ) async {
    await open(tester, const ToolsScreen());
    // It is a catalogue entry in the tools group, so the shelf draws it as a
    // card. The row it used to be inside the analysis card is gone, and the
    // analysis card does not offer it twice.
    expect(
      find.byKey(const ValueKey('tools-straining-actions')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('tools-link-straining-actions')),
      findsNothing,
    );

    // And the analysis card is a door to the analysis screen, not to a namesake:
    // the register proves this capability from this file, so the file has to
    // reach the screen itself.
    final card = find.byKey(const ValueKey('tools-analysis'));
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AnalysisScreen), findsOneWidget);
  });

  testWidgets('every entry says where its numbers come from, or says nothing', (
    tester,
  ) async {
    await open(tester, const ToolsScreen());
    // The rule: a card states its source when the tool has one, and prints no
    // line at all when it only collects what the engines worked out. What is
    // not allowed is a card that states a source it does not have - the shelf
    // said "unit-load theorem" on the reports and the sheet set, which looked
    // like provenance and was not.
    const collectors = {
      'aggregate',
      'schedules',
      'bar-schedules',
      'autocad',
      'reports',
    };
    for (final entry in _shelf()) {
      final line = find.byKey(ValueKey('tools-source-${entry.id}'));
      if (collectors.contains(entry.id)) {
        expect(line, findsNothing, reason: '${entry.id} states a source it has not got');
        continue;
      }
      expect(line, findsOneWidget, reason: '${entry.id} states no source');
      final text = tester.widget<Text>(line).data ?? '';
      expect(
        text,
        anyOf([
          startsWith('● code'),
          startsWith('◇ office'),
          startsWith('◆ method'),
          startsWith('▷ entered'),
          startsWith('◐ code'),
          startsWith('▣ book'),
          startsWith('○ workbook'),
        ]),
        reason: 'tools-${entry.id} has no source kind',
      );
    }
  });

  testWidgets('the page reads in Arabic and in English', (tester) async {
    await open(tester, const ToolsScreen());
    expect(find.text('Calculation tools'), findsOneWidget);
    expect(find.text('أدوات الحساب'), findsNothing);

    AppState.instance.setLanguage('ar');
    await tester.pumpWidget(appFrame(const ToolsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('أدوات الحساب'), findsOneWidget);
    // No card is left in English on the Arabic page: every tool the catalogue
    // puts on the shelf has its Arabic word, and the shelf draws the catalogue.
    for (final entry in _shelf()) {
      expect(
        find.text(entry.title),
        findsNothing,
        reason: '${entry.id} stayed English on the Arabic page',
      );
    }
    // The language is a project value and the write is debounced; the timer has
    // to run out before the test ends.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('both themes draw the whole section', (tester) async {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      await open(tester, const ToolsScreen());
      await tester.pumpWidget(
        appFrame(const ToolsScreen(), brightness: brightness),
      );
      await tester.pumpAndSettle();
      expect(cards(), findsNWidgets(_shelf().length));
      expect(tester.takeException(), isNull);
    }
  });
}
