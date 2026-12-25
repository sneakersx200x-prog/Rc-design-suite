// «المشروع مش بيبقبل تغيير الاسم» - the rename box opened with the old name in it
// and the caret at the end, so typing a new name appended to the old one and he
// read the result as a rename that did not work. The field now opens with the
// old name selected, so the first keystroke replaces it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

void main() {
  // The store holds a debounce timer: a test that ends with one
  // pending fails on its own timer, not on what it tested.
  tearDown(() {
    AppState.instance.store.dispose();
  });

  testWidgets('the rename box opens with the old name selected', (t) async {
    final dir = Directory.systemTemp.createTempSync('rename-field');
    final store = ProjectStore(root: dir);
    AppState.instance.store = store;
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    final p = Project(name: 'مشروع جديد');
    await t.pumpWidget(
      MaterialApp(
        home: ProjectsScreen(store: store, initial: [p]),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('RENAME').first);
    await t.pump(const Duration(milliseconds: 200));

    final field = t.widget<TextField>(find.byType(TextField).first);
    final c = field.controller!;
    expect(c.text, 'مشروع جديد');
    expect(
      c.selection,
      const TextSelection(baseOffset: 0, extentOffset: 10),
      reason: 'typing must replace the old name, not append to it',
    );

    // Typing the way he does: the old name goes away and only the new one stays.
    await t.enterText(find.byType(TextField).first, 'فيلا زهراء');
    await t.pump(const Duration(milliseconds: 100));
    expect(
      t.widget<TextField>(find.byType(TextField).first).controller!.text,
      'فيلا زهراء',
    );

    dir.deleteSync(recursive: true);
  });
}
