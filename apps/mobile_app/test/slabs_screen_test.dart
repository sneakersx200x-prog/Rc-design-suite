import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

void main() {
  testWidgets('the one slabs screen opens on the panel list', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pumpAndSettle();
    // One screen, and its first tab is every bay in the model.
    expect(find.text('PANELS'), findsWidgets);
    expect(find.textContaining('one-way solid'), findsWidgets);
    // The design tabs are still there, on the same screen.
    for (final t in ['GEOMETRY', 'MATERIALS', 'RESULTS']) {
      expect(find.text(t), findsWidgets);
    }
  });

  testWidgets('the sentence and the panel rows print the same two spans', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pumpAndSettle();

    // The notice used to carry 5.0 by 6.0 and L/S 1.20 as text, so a project
    // with other spans was told its own bays were 5 by 6. Both numbers now come
    // from the first panel in the table, and this checks they agree with it.
    final notice = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((d) => d.startsWith('Every bay here is'));
    // The numbers carry bidi isolates around them, so the pattern allows for
    // the isolate characters the screen inserts.
    const n = r'\u2068?([0-9.]+)\u2069?';
    // The sentence says "at most" now: the bay it names is the widest on the
    // screen, not the only one.
    final spans = RegExp('Every bay here is (?:at most )?$n by $n m')
        .firstMatch(notice)!;
    final ratio = RegExp('L/S is $n').firstMatch(notice)!;
    final short = double.parse(spans.group(1)!);
    final long = double.parse(spans.group(2)!);
    expect(short, lessThan(long));
    expect(double.parse(ratio.group(1)!), closeTo(long / short, 0.01));

    // The first panel row prints the same pair.
    final row = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((d) => d.contains('\u00d7') && d.contains('m'));
    expect(row, contains(short.toStringAsFixed(1)));
    expect(row, contains(long.toStringAsFixed(1)));
  });

  testWidgets('the badge and the first panel row say the same word', (
    tester,
  ) async {
    // A project with the seven loads and the survey entered, so the panels are
    // designed and the rows carry steel. Without them every panel says 'not
    // designed: the Loads screen has no ...' and there is no row to compare the
    // badge with - which is the state this screen opens on, not the state this
    // test is about.
    AppState.instance.project = Project(
      name: 'slabs badge',
      modules: {
        'model': {
          'xSpans': [5, 5, 5],
          'ySpans': [6, 6],
          'floors': 5,
          'storeyHeightM': 3.1,
        },
        'slab': {
          'fcu': 30,
          'fy': 400,
          'cover': 20,
          'barDia': 10,
          'thickness': 140,
        },
      },
    );
    enterSurvey();
    enterLoads();
    enterCover();
    addTearDown(() => AppState.instance.project = null);
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const SlabScreen()));
    await tester.pumpAndSettle();

    // The badge used to be the design tab's verdict while the rows carried
    // their own, so the screen said REVIEW at the top and OK on row one. One
    // source now: the list computes the word, the badge prints it.
    final words = {'WORKING', 'PARTIAL', 'REVIEW', 'FAIL', 'INVALID INPUT'};
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    final badgeLine = texts.firstWhere(
      (d) => words.any((w) => d.trim().startsWith(w)),
    );
    // The badge may count how many rows carry the word: PARTIAL . 6 of 6.
    final badge = words.firstWhere((w) => badgeLine.trim().startsWith(w));
    // The first panel row prints its verdict at the end of its steel segment.
    final row = texts.firstWhere(
      (d) => d.contains('mm\u00b2/m') && words.any((w) => d.contains(w)),
    );
    // The segment carries bidi isolates, so the word is read out of it rather
    // than compared to the end of the raw string.
    final found = words.where(row.contains).toList();
    expect(found, [badge]);
  });
}
