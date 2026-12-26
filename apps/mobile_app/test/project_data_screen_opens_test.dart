import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/project_data_screen.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

// The project-data sheet, opened and read. The render is proved by the goldens
// in project_data_screen_test.dart, and that file is tagged golden, so it is
// skipped in an ordinary run and cannot be the proof that the sheet still
// opens. This is that proof: no golden, no fonts, the screen and its words.
//
// It exists because the capability register had no row for the sheet at all -
// the gate's own check found the screen and nothing covered it - and the row it
// now carries needs a proof that runs every time.

Project _project() => Project(
  name: 'عمارة سكنية',
  modified: DateTime(2026, 12, 25, 9, 30),
  modules: {
    'model': {
      'xSpans': <double>[5, 5, 4],
      'ySpans': <double>[6, 6],
      'floors': 6,
    },
    'loads': {'live': 2.0, 'finishes': 1.5},
  },
);

void main() {
  setUp(() {
    AppState.instance.project = _project();
    AppState.instance.setLanguage('ar');
  });

  testWidgets(
    'the sheet opens on the project, and an empty field reads missing',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ProjectDataScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(tester.takeException(), isNull);
      expect(find.byType(ProjectDataScreen), findsOneWidget);
      // The project it is showing, on the page.
      expect(find.text('عمارة سكنية'), findsWidgets);
      // A field the project holds no value for prints the word and no number: the
      // roof live load is empty in this project.
      expect(find.text(tr('missing')), findsWidgets);
    },
  );
}
