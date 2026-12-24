import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/portal_frame_drawing.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/app_state.dart';

import 'app_frame.dart';

// The rigid-frame screen after he used it: a guide he can open, a slider and a
// typing box on every value, a drawing of the frame it solves, the influence
// line of a moving load, and how the load reaches the two columns.
//
// The assertions are about what is on the screen, not about how it is built:
// the painter that is mounted, the number the painter was handed, and the line
// that is drawn.

Iterable<T> _painters<T>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<T>();

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(appFrame(const PortalFrameScreen()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('the screen opens with its guide, its sliders and its drawing', (
    tester,
  ) async {
    await _open(tester);

    // The guide is named where a reader looks for content, and it is a row, not
    // an icon in the bar.
    expect(find.text('دليل شاشة الإطار الجاسئ'), findsOneWidget);

    // Every value on the first screenful has a slider beside a box.
    expect(find.byType(Slider), findsAtLeastNWidgets(4));
    expect(find.byType(TextField), findsAtLeastNWidgets(4));

    // The frame is drawn, with its loads and its joint.
    await tester.scrollUntilVisible(
      find.text('THE FRAME IT SOLVES'),
      300,
      // The screen's own list: every TextField carries a Scrollable of its
      // own, so `.first` resolved to a text field's and came back empty.
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    expect(_painters<PortalFramePainter>(tester), isNotEmpty);
  });

  testWidgets('typing a bay moves the drawing', (tester) async {
    await _open(tester);

    // The first field on the screen is the bay.
    await tester.enterText(find.byType(TextField).first, '8.5');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.scrollUntilVisible(
      find.text('THE FRAME IT SOLVES'),
      300,
      // The screen's own list: every TextField carries a Scrollable of its
      // own, so `.first` resolved to a text field's and came back empty.
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();

    // The span the painter was handed, read off its geometry: the design is
    // null until the inputs are complete, and the frame is drawn either way.
    final after = _painters<PortalFramePainter>(tester)
        .first
        .geometry
        .input
        .spanM;
    expect(after, 8.5);
  });

  testWidgets('the influence line panel draws and its pick changes the line', (
    tester,
  ) async {
    // A project with no grades yet: the grades come from the project's
    // materials, and the two fields on the screen are read-only because of it.
    AppState.instance.project = null;
    final project = AppState.instance.startProjectIfNone('portal-influence');
    addTearDown(() => AppState.instance.project = null);
    await _open(tester);
    // The screen's own list: every TextField carries a Scrollable of its own,
    // so `.first` resolved to a text field's and came back empty.
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('INFLUENCE LINES'),
      300,
      scrollable: list,
    );
    await tester.pump();

    // With no grade there is no stiffness for a unit load to walk: the panel
    // says so and the painter is handed no line, rather than a flat one.
    expect(_painters<PortalInfluencePainter>(tester).first.line, isNull);

    // The grade is the one input the line needs beyond the geometry, and it is
    // the project's: the fields are read-only because the grades belong to the
    // project's materials. Entering it in the project draws the line while the
    // steel grade, the loads and the bars are still missing - the line does not
    // use them, and waiting for them left this panel printing axes on a screen
    // that could already draw it.
    project.setValue('slab', 'fcu', 30.0);
    // The project's write is debounced: let it land, then hand the screen a new
    // state so it reads the grade the way it does when the phone opens it.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(appFrame(PortalFrameScreen(key: UniqueKey())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.scrollUntilVisible(
      find.text('INFLUENCE LINES'),
      300,
      scrollable: list,
    );
    await tester.pump();

    expect(_painters<PortalInfluencePainter>(tester), isNotEmpty);
    final first = _painters<PortalInfluencePainter>(tester).first;
    expect(first.line!.label, 'M midspan');

    // Pick another response: the chart draws that line instead.
    await tester.tap(find.textContaining('R left').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      _painters<PortalInfluencePainter>(tester).first.line!.label,
      'R left',
    );
  });

  testWidgets('the load distribution lists all three cases', (tester) async {
    await _open(tester);
    await tester.scrollUntilVisible(
      find.text('LOAD DISTRIBUTION'),
      300,
      // The screen's own list: every TextField carries a Scrollable of its
      // own, so `.first` resolved to a text field's and came back empty.
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    expect(find.text('Dead + live over the whole bay'), findsOneWidget);
    expect(find.text('Dead everywhere, live on the left half'), findsOneWidget);
    expect(
      find.text('Dead everywhere, live on the right half'),
      findsOneWidget,
    );
  });

  testWidgets('a field that is not a number stops the screen and names it', (
    tester,
  ) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // The drawing is gone and the reason is on screen.
    expect(_painters<PortalFramePainter>(tester), isEmpty);
    expect(find.textContaining('Bay L'), findsWidgets);
  });
}
