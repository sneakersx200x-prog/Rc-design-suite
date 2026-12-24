// The tools section, held to the four things he asked of it: it is reachable
// from the home page, every entry opens the screen it names, every entry says
// where its numbers come from, and the page reads in both languages and both
// themes.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/levels_screen.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/seismic_screen.dart';
import 'package:astruct/tools_screen.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

/// Every entry, and the screen it must open. The id is the card's key, so the
/// test taps the door a reader taps.
const Map<String, Type> _doors = {
  'analysis': AnalysisScreen,
  'straining-actions': FrameActionsScreen,
  'rigid-frame': PortalFrameScreen,
  'influence': InfluenceScreen,
  'frame-loads': FrameLoadsScreen,
  'loads': LoadsScreen,
  'wind': WindScreen,
  'seismic': SeismicScreen,
  'load-chain': LoadChainScreen,
  'punching': PunchingScreen,
  'charts': ChartsScreen,
  'aggregate': AggregateScreen,
  'levels': LevelsScreen,
  'geotech': GeotechScreen,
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
        !(w.key as ValueKey<String>).value.startsWith('tools-source-'),
  );

  testWidgets('the section is reachable from the home page', (tester) async {
    await open(tester, const HomePremium());
    final card = find.byKey(const ValueKey('home-page-tools'));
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
    final bar = find.descendant(
      of: find.byType(BottomNavigationBar).evaluate().isEmpty
          ? find.byType(Scaffold).first
          : find.byType(BottomNavigationBar),
      matching: find.text('Tools'),
    );
    expect(bar, findsWidgets);
    await tester.tap(bar.first);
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
    expect(find.text('خطوط التأثير'), findsOneWidget);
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
