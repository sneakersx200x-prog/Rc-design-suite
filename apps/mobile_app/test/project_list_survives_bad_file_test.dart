import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// One unreadable file in the folder must not hide the projects that are fine.
// A list that throws leaves the screen on its spinner, which is indistinguishable
// from "all my projects are gone".
void main() {
  // The store holds a debounce timer: a test that ends with one
  // pending fails on its own timer, not on what it tested.
  tearDown(() {
    AppState.instance.store.dispose();
  });

  test('a corrupt file does not hide the good projects', () async {
    final tmp = await Directory.systemTemp.createTemp('astruct-bad');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final store = ProjectStore(root: tmp);
    addTearDown(store.dispose);

    final good = await store.create('عمارة سليمة');
    good.setValue('model', 'floors', 4);
    await store.save(good);

    await File('${tmp.path}/broken.json').writeAsString('{ not json');
    await File(
      '${tmp.path}/wrong-type.json',
    ).writeAsString('{"schema": 1, "name": 12, "engine": "x", "modules": {}}');

    final list = await store.list();
    expect(
      list.map((p) => p.name).toList(),
      contains('عمارة سليمة'),
      reason: 'the readable project must still be listed',
    );
    final only = list.firstWhere((p) => p.name == 'عمارة سليمة');
    expect(only.number('model', 'floors', 0), 4);
  });
}
