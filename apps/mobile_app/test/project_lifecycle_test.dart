import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/project_store.dart';

// A project is created, renamed and deleted, and each step is read back from
// the store rather than from the object the step returned. He has now reported
// three project operations failing on his phone (a thickness edit that came
// back, a project that was not created, a rename and a delete that did nothing),
// and three symptoms with one cause is usually one cause: what is written is not
// what is read back. This walks the whole cycle on the store, which is what a
// widget test cannot prove.

void main() {
  late Directory tmp;
  late ProjectStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-project-lifecycle');
    store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'a project is created, renamed and deleted, and the store agrees',
    () async {
      // 1. Created.
      final made = await store.create('مشروع أول');
      var listed = await store.list();
      expect(listed.map((p) => p.name), contains('مشروع أول'));

      // Something in it, so "the contents go with it" can be checked.
      made.setValue('model', 'floors', 7);
      await store.save(made);
      await store.flush(made);

      // 2. Renamed, then read back from disk, not from the returned object.
      final renamed = await store.rename(made, 'مشروع باسم تاني');
      expect(renamed.name, 'مشروع باسم تاني');
      final afterRename = await ProjectStore(root: tmp).list();
      expect(
        afterRename.map((p) => p.name),
        contains('مشروع باسم تاني'),
        reason: 'the new name was not on disk after a fresh read',
      );
      expect(
        afterRename.map((p) => p.name),
        isNot(contains('مشروع أول')),
        reason: 'the old name still exists as a second project',
      );
      final reopened = afterRename.firstWhere(
        (p) => p.name == 'مشروع باسم تاني',
      );
      expect(
        reopened.number('model', 'floors', 0),
        7,
        reason: 'the rename lost the project data',
      );

      // 3. Deleted, then read back again.
      await store.delete(renamed);
      final afterDelete = await ProjectStore(root: tmp).list();
      expect(
        afterDelete.map((p) => p.name),
        isNot(contains('مشروع باسم تاني')),
        reason: 'the project is still listed after it was deleted',
      );

      // 4. And its contents are gone with it, not left as an orphan file.
      final files = tmp
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path)
          .where((p) => p.endsWith('.json'))
          .toList();
      for (final path in files) {
        final text = File(path).readAsStringSync();
        expect(
          text.contains('مشروع باسم تاني'),
          isFalse,
          reason: 'the deleted project still has a file: $path',
        );
      }
    },
  );
}
