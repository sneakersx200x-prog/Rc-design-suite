import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// A delete that leaves the file, or that leaves the project open, reads as a
// button that does nothing: the list rebuilds, the file is read again, and the
// project is back. These hold the file, the list, the open project and a restart.

void main() {
  late Directory dir;
  late ProjectStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astruct-delete');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('the file is gone from the disk, not only from the list', () async {
    final p = await store.create('first');
    expect(await File('${dir.path}/${p.fileName}').exists(), isTrue);
    await store.delete(p);
    expect(await File('${dir.path}/${p.fileName}').exists(), isFalse);
    expect(await ProjectStore(root: dir).list(), isEmpty);
  });

  test(
    'deleting the open project closes it, and it does not come back',
    () async {
      final p = await store.create('first');
      AppState.instance.project = p;
      await AppState.instance.deleteProject(p);
      expect(
        AppState.instance.project,
        isNull,
        reason: 'the deleted project is still the open one',
      );

      // A restart must not find it: nothing may write it back after the delete.
      final again = await ProjectStore(root: dir).list();
      expect(again, isEmpty);
    },
  );

  test('deleting one of two leaves the other exactly as it was', () async {
    final a = await store.create('first');
    final b = await store.create('second');
    a.setValue('model', 'slabThicknessM', 0.14);
    await store.save(a);
    await store.delete(b);

    final again = await ProjectStore(root: dir).list();
    expect(again.map((e) => e.name), ['first']);
    expect(again.single.number('model', 'slabThicknessM', 0), 0.14);
  });

  test(
    'deleting the last project leaves an empty list, not an error',
    () async {
      final only = await store.create('only');
      await store.delete(only);
      expect(await store.list(), isEmpty);
      expect(await ProjectStore(root: dir).list(), isEmpty);
    },
  );

  test(
    'a deleted project is not written back by a save that was in flight',
    () async {
      final p = await store.create('first');
      AppState.instance.project = p;
      // A save queued for the project, then the delete: the delete is what the
      // engineer asked for, and it must be the last thing on the disk.
      final saving = store.save(p);
      await store.delete(p);
      await saving;
      expect(
        await File('${dir.path}/${p.fileName}').exists(),
        isFalse,
        reason: 'a save that was in flight wrote the deleted project back',
      );
    },
  );
}
