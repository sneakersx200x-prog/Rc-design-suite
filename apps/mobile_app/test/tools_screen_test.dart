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
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/tools_screen.dart';

import 'app_frame.dart';

/// Every entry, and the screen it must open. The id is the card's key, so the
/// test taps the door a reader taps.
const Map<String, Type> _doors = {
  'analysis': AnalysisScreen,
  'frame': InfluenceScreen,
  'influence': InfluenceScreen,
};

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

  testWidgets('every entry opens the screen it names', (tester) async {
    await open(tester, const ToolsScreen());
    expect(cards(), findsNWidgets(_doors.length));
    for (final door in _doors.entries) {
      final card = find.byKey(ValueKey('tools-${door.key}'));
      expect(card, findsOneWidget, reason: 'no card for ${door.key}');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        find.byType(door.value),
        findsWidgets,
        reason: 'tools-${door.key} did not open ${door.value}',
      );
      // Back to the section for the next door.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the analysis card carries the straining actions inside it', (
    tester,
  ) async {
    await open(tester, const ToolsScreen());
    // One card, and the second screen on the same subject is a row inside it:
    // the page is a list of tools and he counts cards.
    final link = find.byKey(const ValueKey('tools-link-straining-actions'));
    expect(link, findsOneWidget);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(FrameActionsScreen), findsWidgets);
  });

  testWidgets('every entry says where its numbers come from', (tester) async {
    await open(tester, const ToolsScreen());
    final sources = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('tools-source-'),
    );
    expect(
      sources,
      findsNWidgets(_doors.length),
      reason: 'an entry with no source is a number asking to be trusted',
    );
    // And each says which kind of source it is, in a word.
    for (final door in _doors.keys) {
      final line = find.byKey(ValueKey('tools-source-${door}'));
      final text = tester.widget<Text>(line).data ?? '';
      expect(
        text,
        anyOf([
          startsWith('● code'),
          startsWith('◇ office'),
          startsWith('◆ method'),
          startsWith('◇ NO SOURCE'),
          startsWith('▷ entered'),
          startsWith('◐ code'),
          startsWith('▣ book'),
          startsWith('○ workbook'),
        ]),
        reason: 'tools-$door has no source kind',
      );
    }
  });

  testWidgets('the page reads in Arabic and in English', (tester) async {
    await open(tester, const ToolsScreen());
    expect(find.text('Structural analysis'), findsOneWidget);
    expect(find.text('التحليل الإنشائي'), findsNothing);

    AppState.instance.setLanguage('ar');
    await tester.pumpWidget(appFrame(const ToolsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('التحليل الإنشائي'), findsOneWidget);
    // The heading and the entry say the same words, which is the point: the
    // section is two subjects and one of them has a single door.
    expect(find.text('خطوط التأثير'), findsNWidgets(2));
    // No entry is left in English on the Arabic page.
    for (final title in ['Structural analysis', 'Influence lines', 'Wind']) {
      expect(find.text(title), findsNothing, reason: '$title stayed English');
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
      expect(cards(), findsNWidgets(_doors.length));
      expect(tester.takeException(), isNull);
    }
  });
}
