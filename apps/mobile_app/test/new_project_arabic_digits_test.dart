import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/project_store.dart';

// "صلحت إضافة المشروع؟" He adds a project on an Arabic keyboard, so the name is
// Arabic and the numbers arrive as Arabic-Indic digits with the Arabic decimal
// separator. A field that rejects those makes adding a project fail with no
// message, which is what he reported.
void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-arabic');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  testWidgets('a project typed on an Arabic keyboard is created and stored', (
    tester,
  ) async {
    await tester.runAsync(() => AppState.instance.ensureLoaded());

    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: NewProjectScreen(store: AppState.instance.store)),
    );
    await tester.pump();

    Finder fieldWithText(String t) => find.byWidgetPredicate(
      (w) => w is TextField && w.controller?.text == t,
      description: 'a field showing "$t"',
    );

    // Typed the way his keyboard types: Arabic name, Arabic-Indic digits, the
    // Arabic decimal separator.
    // The name field opens empty (it used to carry "مشروع جديد", and typing
    // into it appended), so it is the first field on the form, not a field
    // holding a particular text.
    await tester.enterText(find.byType(TextField).first, 'فيلا زهراء المعادي');
    await tester.pump();
    await tester.enterText(fieldWithText('5, 5, 5'), '٤ ٦٫٥ ٥٫٢٥');
    await tester.pump();
    await tester.enterText(fieldWithText('6, 6'), '٧ ٥٫٥');
    await tester.pump();
    await tester.enterText(fieldWithText('5'), '٦');
    await tester.pump();
    await tester.enterText(fieldWithText('3.1'), '٣٫٢٠');
    await tester.pump();

    final button = find.text('Create the project');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    // The create path awaits real file I/O several times over, so wall clock
    // has to pass in the real zone and the fake zone has to be flushed between
    // each step. One round of each is not enough: the button sat on "Saving…".
    for (var i = 0; i < 14; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
    }

    // Poll for the finished project: the form saves the file, then the
    // geometry, and a fixed wait reads whichever landed first.
    late List<Project> stored;
    var found = null as Project?;
    for (var i = 0; i < 60 && found == null; i++) {
      stored = (await tester.runAsync(() => AppState.instance.store.list()))!;
      for (final p in stored) {
        if (p.name == 'فيلا زهراء المعادي' &&
            p.numbers('model', 'xSpans', const []).isNotEmpty) {
          found = p;
        }
      }
      if (found == null) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
    }
    final names = stored.map((p) => p.name).toList();
    expect(
      names,
      contains('فيلا زهراء المعادي'),
      reason: 'the project must be created and stored; the list is $names',
    );
    final p = found!;
    expect(p.numbers('model', 'xSpans', const []), [4.0, 6.5, 5.25]);
    expect(p.numbers('model', 'ySpans', const []), [7.0, 5.5]);
    expect(p.number('model', 'floors', 0), 6);
    expect(p.number('model', 'storeyHeightM', 0), 3.2);
  });
}
