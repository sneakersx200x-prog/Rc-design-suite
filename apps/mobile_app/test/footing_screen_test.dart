// Selection behaviour on the footings screen: the section drawing and the
// detail card are both derived from the selected footing's result, and the
// screen opens on the footing that uses most of the allowable soil pressure.
//
// There is no workbook in this path any more. The screen opens with its own
// columns, designs them on the engine, and the INPUTS tab edits them.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_screen.dart';

import 'app_frame.dart';

/// The footing the DETAIL tab says it is showing, read from its section label.
///
/// The card is long enough that its SECTION header is below the fold on this
/// phone, and a ListView builds the rows it can see: the label is scrolled to
/// rather than assumed to be built. A finder that misses a widget the screen
/// does render is the same class of mistake as a test writing a key nothing
/// reads - the test is looking at a thing that moved.
Future<String> _detailCode(WidgetTester tester) async {
  // The tab's content lives in the same list the FOOTINGS tab scrolls, and the
  // list keeps its offset when the tab changes: after scrolling to the last
  // footing, DETAIL opens scrolled past its own SECTION header. So the list is
  // taken back to the top first, then the header is looked for.
  final list = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Scrollable),
  );
  if (find.text('SECTION').evaluate().isEmpty) {
    for (var i = 0; i < 6 && find.text('SECTION').evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, 600));
      await tester.pumpAndSettle();
    }
  }
  if (find.text('SECTION').evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text('SECTION'),
      200,
      scrollable: list,
    );
  }
  final label = tester
      .widgetList<SectionLabel>(find.byType(SectionLabel))
      .firstWhere((l) => l.text == 'SECTION');
  return label.trailing ?? '';
}

double _drawnB(WidgetTester tester) => tester
    .widget<FootingSectionDrawing>(find.byType(FootingSectionDrawing))
    .sizeBM;

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUp(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
    AppState.instance.startProjectIfNone('footing screen test');
    // A building and a survey: the footings are seeded from the model's own
    // columns, and a project with no grid has no columns to seed from. The
    // column's load comes from the chain, which needs the loads, and its length
    // from the levels, which need the survey.
    enterSurvey();
    enterCover();
    enterLoads();
    // The haunch is this screen's own number: the engine's 400 is a suggestion,
    // and the strip above the sheet refuses on it like the grades.
    AppState.instance.touch('footings', 'haunchSingle', 400.0);
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.touch('model', 'xSpans', <double>[5, 5, 5]);
    AppState.instance.touch('model', 'ySpans', <double>[6, 6]);
    AppState.instance.touch('model', 'floors', 5);
    AppState.instance.reseedFootingsFromChain();
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    enterFootingInputs();
  });
  setUpAll(_loadManrope);

  // The design the screen computes is the engine's answer for its own columns,
  // so the test's expectation comes from the same two things the screen uses.
  // The shared project, not a fresh one: a fresh one has no allowable bearing
  // pressure and would design nothing, which is the behaviour the engine now
  // has on purpose.
  FootingsDesign expected() => FootingsProject.shared.design();

  testWidgets('opens on the governing footing and follows a tap', (
    tester,
  ) async {
    final design = expected();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();

    // The list names every footing the project holds. The rows below the fold
    // are built as they are scrolled to, so each one is reached rather than
    // assumed on screen: the project has a footing per column now, not the four
    // starter examples that used to fit on one page.
    for (final r in design.results) {
      await tester.scrollUntilVisible(
        find.text(r.code),
        300,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text(r.code), findsWidgets);
    }

    // The screen opens on the governing row, so the detail is read without a
    // tap: the journey a test invents by tapping first is a journey the product
    // does not have, and the two failures this test used to report were that
    // fiction failing, not the screen.
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    final first = design.results.first;
    expect(await _detailCode(tester), first.code);
    expect(_drawnB(tester), closeTo(first.sizeBM, 1e-9));

    // The tap proves the one thing it actually proves: a second row changes the
    // detail. That is real behaviour, and dropping it would be the weakening
    // this test exists to prevent.
    await tester.tap(find.text('FOOTINGS'));
    await tester.pumpAndSettle();
    final second = design.results[1];
    await tester.scrollUntilVisible(
      find.text(second.code),
      300,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text(second.code).first);
    await tester.pumpAndSettle();
    // A row tap returns to the list, with the drift strip when the chain has
    // moved under the design; the detail is the DETAIL tab's.
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    expect(await _detailCode(tester), second.code);
  });

  testWidgets('the detail card names the selected footing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    expect(await _detailCode(tester), isNotEmpty);
  });

  testWidgets('the inputs tab carries the columns the design came from', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();

    // The rows are the project's own - one per column of the model - and not
    // the four starter examples the screen used to open on. The first row's
    // load is the one the load chain computes for that column.
    FootingsProject.shared = FootingsProject();
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();
    final project = FootingsProject.shared;
    // The state chip opens the body now, so the first row sits lower than it
    // did: the walk scrolls to the row the way a person does.
    await tester.scrollUntilVisible(
      find.text(project.columns.first.code),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(project.columns.first.code), findsWidgets);
    // The table the cover comes from is an input at the top of this tab.
    expect(find.textContaining('Exposure class'), findsWidgets);
    expect(find.textContaining('Table 4-13'), findsWidgets);
    // The rows below the fold are built as they are scrolled to, so the last
    // one is reached rather than assumed on screen.
    await tester.scrollUntilVisible(
      find.text(project.columns.last.code),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(project.columns.last.code), findsWidgets);
  });

  testWidgets('editing a load redesigns the footing it belongs to', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();

    // The first row's load, doubled, with Arabic-Indic digits because that is
    // what his keyboard types. The number is the load chain's own for that
    // column, not the 1500 the four starter rows used to carry.
    // By its label, not by its value: 664.2 against 664 is a coincidence of
    // formatting, and a finder that depends on how a number is printed breaks
    // the next time someone changes a decimal. The label is stable.
    await tester.scrollUntilVisible(
      find.text('Pu kN'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final field = find.widgetWithText(TextFormField, 'Pu kN').first;
    // The design the screen is showing before the edit, read from the same
    // object the screen reads: a second model of the world built here from the
    // starter rows was a different project, and its size was a different number.
    final before = FootingsProject.shared.design().results.first.sizeBM;
    await tester.enterText(field, '٣٠٠٠');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // The design the screen now shows is the engine's answer for the bigger
    // column, and it is bigger than it was.
    final bigger = FootingsProject.shared.design().results.first.sizeBM;
    expect(bigger, greaterThan(before));
    // The edit landed on the project, and the design it belongs to is bigger.
    // The card is not read here: a load edited by hand is not the chain's any
    // more, so the screen puts its drift strip over the numbers - which is the
    // right thing to show and the wrong thing to assert a size against. The
    // size is asserted on the object the card reads.
    expect(FootingsProject.shared.columns.first.puKN, 3000);
    expect(bigger, greaterThan(before));
    // The project save is debounced; let its timer run out before the test ends,
    // or the framework reports it as a leak.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'with no grades the screen refuses in words, not with an empty table',
    (t) async {
      // The engine returns no design when a grade is missing, and an empty
      // result is a number nobody can read. The screen turns it into INVALID
      // INPUT and names what is missing; without this test the turn is
      // unguarded, and a silent zero would look like a project with no
      // footings rather than a project that is not ready to have any.
      AppState.instance.project = null;
      FootingsProject.resetShared();
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);

      await t.pumpWidget(const MaterialApp(home: FootingScreen()));
      await t.pump(const Duration(milliseconds: 50));

      final text = t
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? '')
          .join(' | ');
      expect(text, contains('INVALID INPUT'));
      expect(text, contains('Not computed:'));
      expect(text, contains('concrete grade f_cu'));
      expect(text, contains('steel grade f_y'));
      expect(text, contains('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN'));
      // And no footing row is offered for a design that was never made.
      expect(find.byType(FootingSectionDrawing), findsNothing);
    },
  );
}
