import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/columns_store.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

import 'app_frame.dart';

// A column the plan placed off the grid is in the model and in the 3D, and it is
// not designed on the column sheet. The sheet has to say that, and say why: a
// column that is in his plan and silently absent from the design is the same
// defect as a value that never reached the model, because the plan is where he
// looks to see what he has.

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-drawn-said');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'عمود برّه الشبكة',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
      storeyHeightM: 3.1,
    );
    // The design load the test designs on, written as the seven inputs a
    // project stores: the project is handed loads, not a factored result.
    putLoadsFor(AppState.instance.project!, 10);
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  List<String> texts(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .toList();

  testWidgets('the column sheet names the drawn column and why it is not '
      'designed here', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    saveColumnRow(const ColumnInput(id: 'P1', x: 7.25, y: 4.25));

    await tester.pumpWidget(
      appFrame(const ColumnScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();

    final said = texts(tester)
        .firstWhere((t) => t.contains('off the grid'), orElse: () => '');
    // ignore: avoid_print
    print('DRAWN COLUMN SAID: $said');
    expect(said, contains('one column'));
    expect(said, contains('P1 at 7.25, 4.25'));
    expect(said, contains('no frame carries them'));
  });

  testWidgets('a project with no drawn column says nothing about one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      appFrame(const ColumnScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();

    expect(
      texts(tester).any((t) => t.contains('off the grid')),
      isFalse,
      reason: 'a sentence about a column that does not exist is noise',
    );
  });
}
