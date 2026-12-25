// Picking a project has to open it. The row used to move the CURRENT chip and
// stop there: the store knew which project was active, the app did not, and the
// list he was standing on was still the list. He reported it as "I pick a
// project and it does not open, it just says it is open".
//
// The assertion is on the destination, not on the state variable: a test that
// reads AppState or the store would have passed on the broken code, because the
// state did change. What did not happen was the screen.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/app_bottom_bar.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

import 'app_frame.dart';
import 'support/memory_store.dart';

/// The Projects item on the bar, and only that one: the home screen prints the
/// word as a heading too.
final _barProjects = find.descendant(
  of: find.byType(AppBottomBar),
  matching: find.text('Projects'),
);

void main() {
  late MemoryStore store;

  setUp(() {
    store = MemoryStore();
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
  });

  testWidgets(
    'picking a project opens it, and the home screen carries its name',
    (t) async {
      store.seed('برج المعادي');
      store.seed('فيلا زهراء');

      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);

      await t.pumpWidget(appFrame(const HomePremium()));
      await t.pumpAndSettle();

      // The app's own way in: the Projects item on the bar. The home screen
      // carries a Projects heading of its own now, so the bar is named rather
      // than the word.
      await t.tap(_barProjects);
      await t.pumpAndSettle();
      expect(find.byType(ProjectsScreen), findsOneWidget);

      await t.tap(find.text('فيلا زهراء'));
      await t.pumpAndSettle();

      // The list is behind him, not in front of him.
      expect(find.byType(ProjectsScreen), findsNothing);
      // And what he landed on says which project he opened.
      expect(find.byType(HomePremium), findsOneWidget);
      expect(find.text('فيلا زهراء'), findsOneWidget);
      expect(AppState.instance.project?.name, 'فيلا زهراء');
    },
  );

  // The other half of "it opens": the app is on that project's numbers, not the
  // ones it was already showing. A row marked active with the old building
  // behind it is the same complaint with a different screen on top.
  testWidgets('the project that opens is the one the screens read', (t) async {
    final tower = Project(
      name: 'برج المعادي',
      modules: {
        'model': {
          'xSpans': <double>[4.00, 6.50, 5.25],
          'ySpans': <double>[7.00, 5.50],
          'floors': 6,
          'storeyHeightM': 3.20,
        },
      },
    );
    final villa = Project(
      name: 'فيلا زهراء',
      modules: {
        'model': {
          'xSpans': <double>[5.00, 5.00, 5.00],
          'ySpans': <double>[6.00, 6.00],
          'floors': 3,
          'storeyHeightM': 3.10,
        },
      },
    );
    store.save(tower);
    store.save(villa);
    // He is in the villa; the tower is the one he picks.
    AppState.instance.project = villa;
    store.setActive(villa);

    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(appFrame(const HomePremium()));
    await t.pumpAndSettle();
    await t.tap(_barProjects);
    await t.pumpAndSettle();
    await t.tap(find.text('برج المعادي'));
    await t.pumpAndSettle();

    expect(AppState.instance.project?.name, 'برج المعادي');
    // The model the screens draw and the engines design from.
    final model = AppState.instance.model;
    expect(model.xSpans, <double>[4.00, 6.50, 5.25]);
    expect(model.ySpans, <double>[7.00, 5.50]);
    expect(model.floors, 6);
    expect(model.storeyHeightM, closeTo(3.20, 1e-9));
  });
}
