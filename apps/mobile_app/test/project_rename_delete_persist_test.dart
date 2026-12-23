// A rename that changes the object in the hand and not the file is the defect
// that reads as "the app ignores me": the row shows the new name until the tab
// is opened again, and then the old one is back. Same for a delete that only
// leaves the list in memory.
//
// These tests never read the object they just changed. They open a second store
// over the same folder, which is what a restart does, and read the list from
// there. What the disk holds is the answer.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/project_store.dart';

void main() {
  late Directory tmp;
  late ProjectStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-rename-delete');
    store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  /// What a restart sees: a store opened fresh over the same folder.
  Future<List<String>> namesAfterRestart() async {
    final again = ProjectStore(root: tmp);
    try {
      final list = await again.list();
      return list.map((p) => p.name).toList();
    } finally {
      again.dispose();
    }
  }

  test('a rename is on disk, not only in the object that was renamed', () async {
    final p = await store.create('برج المعادي', sourceBuild: 'build311');
    await store.flush(p);
    expect(await namesAfterRestart(), ['برج المعادي']);

    final renamed = await store.rename(p, 'برج الزمالك');
    await store.flush(renamed);

    // The object in the hand, and the file, are two different claims. The file
    // is the one that survives closing the app.
    expect(renamed.name, 'برج الزمالك');
    expect(await namesAfterRestart(), [
      'برج الزمالك',
    ], reason: 'the rename is in the object but not on disk');
  });

  test('a rename keeps the numbers the project was carrying', () async {
    final p = await store.create('مشروع أ', sourceBuild: 'build311');
    p.setValue('slab', 'fcu', 35.0);
    await store.flush(p);

    final renamed = await store.rename(p, 'مشروع ب');
    await store.flush(renamed);

    final again = ProjectStore(root: tmp);
    try {
      final read = (await again.list()).single;
      expect(read.name, 'مشروع ب');
      // A rename is a label change. A file written from a copy that lost its
      // modules would come back with the new name and none of the inputs.
      expect(read.value('slab', 'fcu'), 35.0);
    } finally {
      again.dispose();
    }
  });

  test('a delete is off the disk, not only out of the list', () async {
    final keep = await store.create('يفضل', sourceBuild: 'build311');
    final drop = await store.create('يتشال', sourceBuild: 'build311');
    await store.flush(keep);
    await store.flush(drop);
    expect((await namesAfterRestart()).toSet(), {'يفضل', 'يتشال'});

    await store.delete(drop);

    expect(await namesAfterRestart(), [
      'يفضل',
    ], reason: 'the deleted project comes back when the store is read again');
    expect(File('${tmp.path}/${drop.fileName}').existsSync(), isFalse);
  });

  test(
    'a delete is not undone by a write that was still in the queue',
    () async {
      final p = await store.create('مؤقت', sourceBuild: 'build311');
      await store.flush(p);
      // A save that has not landed yet is exactly the state a screen leaves behind
      // when the user edits and then deletes in the same second.
      p.setValue('slab', 'fcu', 40.0);
      store.saveSoon(p);
      await store.delete(p);

      expect(
        await namesAfterRestart(),
        isEmpty,
        reason: 'a queued write brought the deleted project back',
      );
    },
  );
}
