import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

void main() {
  late Directory dir;
  late ProjectStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rename-probe');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  testWidgets('rename as he does it: the field already holds the old name', (t) async {
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final p = Project(name: 'مشروع جديد');
    await store.save(p);
    await t.pumpWidget(MaterialApp(home: ProjectsScreen(store: store, initial: [p])));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));

    final rename = find.text('RENAME');
    // ignore: avoid_print
    print('RENAME FOUND ${rename.evaluate().length}');
    await t.tap(rename.first);
    await t.pumpAndSettle();
    final fields = find.byType(TextField);
    // ignore: avoid_print
    print('FIELDS ${fields.evaluate().length} text=${fields.evaluate().isEmpty ? '' : (t.widget<TextField>(fields.first).controller!.text)}');
    // He types without clearing: this is the phone behaviour.
    await t.enterText(fields.first, 'فيلا زهراء');
    await t.pump();
    await t.tap(find.text('SAVE'));
    await t.pumpAndSettle();
    final list = await t.runAsync(() => store.list());
    // ignore: avoid_print
    print('STORED ${list!.map((e) => e.name).toList()} FILES ${dir.listSync().map((e) => e.path.split('/').last).toList()}');
  });
}
