// The whole sequence, driven through the screen: tap the action, answer the
// dialog, and the list changes. The store is in memory so the test measures the
// screen and not the disk; the disk has its own file.
//
// This is the case that was broken for a day. SheetDialog pops a confirm marker
// and the screen asked showDialog<String>, so the pop threw inside the button's
// own gesture, the dialog never closed, and nothing downstream ever ran. Every
// test that looked for the button passed.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/projects_screen.dart';

import 'support/memory_store.dart';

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

  Future<void> open(
    WidgetTester t, {
    double scale = 1.0,
    bool? cardOpens,
  }) async {
    t.view.physicalSize = const Size(360 * 3, 900 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: ProjectsScreen(store: store, cardOpens: cardOpens),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('RENAME: the new name is on the row and in the store', (t) async {
    store.seed('برج المعادي');
    store.seed('فيلا زهراء');
    await open(t);
    expect(find.text('برج المعادي'), findsOneWidget);

    await t.tap(find.text('RENAME').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'برج الزمالك');
    await t.tap(find.text('SAVE').hitTestable());
    await t.pumpAndSettle();

    // The dialog is gone, which is what the wrong route type stopped.
    expect(find.byType(TextField), findsNothing);
    expect(find.text('برج الزمالك'), findsOneWidget);
    expect(find.text('برج المعادي'), findsNothing);
    expect((await store.list()).map((p) => p.name), contains('برج الزمالك'));
  });

  testWidgets('RENAME cancelled changes nothing', (t) async {
    store.seed('برج المعادي');
    await open(t);
    await t.tap(find.text('RENAME').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'اسم تاني');
    await t.tap(find.text('CANCEL').hitTestable());
    await t.pumpAndSettle();
    expect(find.text('برج المعادي'), findsOneWidget);
    expect((await store.list()).map((p) => p.name), ['برج المعادي']);
  });

  testWidgets('DELETE asks, then the row and the store lose it', (t) async {
    store.seed('برج المعادي');
    store.seed('فيلا زهراء');
    await open(t);
    await t.tap(find.text('DELETE').first);
    await t.pumpAndSettle();
    // The question stands in front of the list, and nothing has gone yet.
    expect((await store.list()).length, 2);
    await t.tap(find.text('DELETE').hitTestable().last);
    await t.pumpAndSettle();
    expect(
      (await store.list()).map((p) => p.name),
      isNot(contains('برج المعادي')),
    );
    expect(find.text('برج المعادي'), findsNothing);
    expect(find.text('فيلا زهراء'), findsOneWidget);
  });

  testWidgets('COPY adds a second row under the new name', (t) async {
    store.seed('برج المعادي');
    await open(t);
    await t.tap(find.text('COPY').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'برج المعادي ٢');
    await t.tap(find.text('SAVE').hitTestable());
    await t.pumpAndSettle();
    expect(find.text('برج المعادي ٢'), findsOneWidget);
    expect((await store.list()).length, 2);
  });

  testWidgets('with the card opening the row, tapping it opens the project', (
    t,
  ) async {
    final p = store.seed('برج المعادي');
    await open(t, cardOpens: true);
    // No OPEN button in this layout: the card is the control.
    expect(find.text('OPEN'), findsNothing);
    expect(find.text('RENAME'), findsOneWidget);
    await t.tap(find.text('برج المعادي'));
    await t.pumpAndSettle();
    expect(store.active?.name, p.name);
  });

  testWidgets('the whole flow holds at text scale 2.0', (t) async {
    store.seed('برج المعادي');
    await open(t, scale: 2.0);
    await t.tap(find.text('RENAME').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'برج الزمالك');
    await t.tap(find.text('SAVE').hitTestable());
    await t.pumpAndSettle();
    expect(find.text('برج الزمالك'), findsOneWidget);
  });
}
