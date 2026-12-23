// The three actions on a project row are the only way to rename or delete one.
// They used to be text links: about 14 px tall, at the bottom of a card, at the
// end of a scrolling list. A test that looked for the word RENAME passed while
// he could not rename anything. So these ask two questions instead: is the
// control big enough to hit, and can it be hit on the phone's own screen at the
// font sizes he uses.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

void main() {
  late Directory dir;
  late ProjectStore store;
  late List<Project> saved;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astruct-reach');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
    // Saved projects, not objects in memory: a row that is not in the store
    // cannot be renamed or deleted, and a test seeded with one proves nothing
    // about what he does on his phone. Created here, outside the widget test's
    // fake clock, because file IO does not advance inside it.
    saved = [
      await store.create('برج المعادي'),
      await store.create('فيلا زهراء'),
      await store.create('مشروع ثالث'),
    ];
  });

  tearDown(() async {
    AppState.instance.project = null;
    store.dispose();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<void> open(
    WidgetTester t, {
    double scale = 2.0,
    double height = 640,
  }) async {
    t.view.physicalSize = Size(360 * 3, height * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: ProjectsScreen(store: store, initial: saved),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('every row carries a button for each action, not a text link', (
    t,
  ) async {
    // Tall enough that all three rows are built: the list builds lazily, and
    // this test is about what a row contains, not about what fits on a phone.
    await open(t, scale: 1.0, height: 2400);
    for (final word in ['RENAME', 'DELETE', 'COPY']) {
      expect(
        find.widgetWithText(TextButton, word),
        findsNWidgets(3),
        reason: '$word is not a button on every row',
      );
    }
  });

  testWidgets('every action is at least 48 by 48', (t) async {
    await open(t, scale: 1.0, height: 2400);
    for (final word in ['RENAME', 'DELETE', 'COPY']) {
      final buttons = find.widgetWithText(TextButton, word);
      for (var i = 0; i < 3; i++) {
        final size = t.getSize(buttons.at(i));
        expect(
          size.height,
          greaterThanOrEqualTo(48.0),
          reason: '$word on row $i is ${size.height} px tall',
        );
        expect(
          size.width,
          greaterThanOrEqualTo(48.0),
          reason: '$word on row $i is ${size.width} px wide',
        );
      }
    }
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the first row is reachable at text scale $scale', (t) async {
      await open(t, scale: scale);
      for (final word in ['RENAME', 'DELETE', 'COPY']) {
        expect(
          find.widgetWithText(TextButton, word).first.hitTestable(),
          findsOneWidget,
          reason: '$word on the first row cannot be hit at scale $scale',
        );
      }
    });
  }

  testWidgets('the last row can be reached by scrolling, and used', (t) async {
    await open(t);
    final rename = find.widgetWithText(TextButton, 'RENAME').last;
    // Drag until the control itself is on screen, not until the row's name is:
    // the name can be visible with the buttons still under the fold.
    await t.dragUntilVisible(
      rename,
      find.byType(Scrollable).first,
      const Offset(0, -120),
    );
    await t.pumpAndSettle();
    expect(rename.hitTestable(), findsOneWidget);
    await t.tap(rename);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  // The two end-to-end interactions (rename and delete driven through the
  // dialog) are not here yet. On this screen the store writes to a real
  // directory, and inside the widget test's fake clock that IO returns before
  // it lands: the screen's refresh reads an empty list and the assertion fails
  // on the harness, not on the app. They need either runAsync around the whole
  // sequence or an in-memory store, and neither is in place. The disk side is
  // held by project_rename_delete_persist_test.dart; the dialog side is held by
  // sheet_dialog_reach_test.dart. What is still unproven by a test is the two
  // joined, and it is named here rather than skipped quietly.
}
