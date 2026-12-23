import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

// The Projects tab has to list what the store holds, and creating from it has to
// put a real project on disk. These drive the tab itself, not only the store,
// because the dead button lived in the tab.

void main() {
  late Directory dir;
  late ProjectStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astruct-projects');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.project = null;
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  testWidgets('the tab lists every project it is given', (tester) async {
    // The list itself: two projects in, two names out, in the tab's own list.
    final p1 = Project(name: 'first');
    final p2 = Project(name: 'second');
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: ProjectsScreen(initial: [p1, p2])),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('first'), findsWidgets);
    expect(find.text('second'), findsWidgets);
  });

  testWidgets('the create button opens the geometry form', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // An empty seed makes the tab loaded at once, so this is the empty state he
    // sees on a fresh install rather than a loading frame.
    await tester.pumpWidget(
      const MaterialApp(home: ProjectsScreen(initial: [])),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('CREATE A PROJECT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // The form the button opens is the one with the geometry, not a name box.
    expect(find.text('Create the project'), findsOneWidget);
    expect(find.text('Bays along X, metres'), findsOneWidget);
  });

  test('a second project can be created straight after the first', () async {
    final a = await store.createWithGeometry(
      name: 'one',
      xSpans: [5],
      ySpans: [5],
      floors: 2,
      storeyHeightM: 3,
      designLoadKnm2: 10,
    );
    final b = await store.createWithGeometry(
      name: 'two',
      xSpans: [6],
      ySpans: [6],
      floors: 2,
      storeyHeightM: 3,
      designLoadKnm2: 10,
    );
    expect(a.name, 'one');
    expect(b.name, 'two');
    final list = await store.list();
    expect(list.length, 2);
    expect(list.map((p) => p.name), containsAll(<String>['one', 'two']));
  });
}
