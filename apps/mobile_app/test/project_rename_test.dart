// Renaming a project: it either completes or leaves the old name intact.
//
// The store removed the old file before writing the new one, so any failure in
// between - a name whose slug collides with another project, a write that
// throws - left the project with no file at all. These tests hold the rename to
// its promise and are written to fail on that shape.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/project_store.dart';

void main() {
  late Directory root;
  late ProjectStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('rename');
    store = ProjectStore(root: root, docsRoot: root);
    await store.directory();
  });

  tearDown(() async {
    if (root.existsSync()) await root.delete(recursive: true);
  });

  test('a rename keeps the project and its contents', () async {
    final p = await store.create('Villa Zahraa');
    p.setValue('model', 'floors', 7);
    await store.save(p);

    final renamed = await store.rename(p, 'برج النيل');
    expect(renamed.name, 'برج النيل');

    final listed = await store.list();
    expect(listed.map((e) => e.name), contains('برج النيل'));
    final again = (await store.list()).firstWhere(
      (e) => e.fileName == renamed.fileName,
    );
    expect(again.number('model', 'floors', 0), 7);
  });

  test('a name that slugifies to nothing still lands somewhere', () async {
    final p = await store.create('Villa');
    p.setValue('model', 'floors', 3);
    await store.save(p);
    await store.rename(p, '!!!');
    final listed = await store.list();
    expect(listed, isNotEmpty);
    expect(listed.first.number('model', 'floors', 0), 3);
  });

  test('renaming onto another project name does not eat either project', () async {
    final a = await store.create('Alpha');
    a.setValue('model', 'floors', 2);
    await store.save(a);
    final b = await store.create('Beta');
    b.setValue('model', 'floors', 9);
    await store.save(b);

    // A rename is a label change now: the file is named after the project's own
    // id, so two projects may carry the same name and neither file is eaten.
    // What the list must not do is hide that two projects now say the same
    // thing: it marks them as duplicates.
    await store.rename(b, 'Alpha');
    expect(b.name, 'Alpha');

    final listed = await store.list();
    final floors = <double>{
      for (final q in listed) q.number('model', 'floors', 0),
    };
    expect(listed.length, 2);
    expect(floors, containsAll(<double>[2, 9]));
  });

  test('a rename that fails leaves the old file where it was', () async {
    final p = await store.create('Gamma');
    p.setValue('model', 'floors', 4);
    await store.save(p);
    final before = p.fileName;

    // A name whose slug cannot be a file on any filesystem: the store must not
    // have deleted the old file before it discovered that.
    try {
      await store.rename(p, 'x' * 400);
    } catch (_) {
      // expected on a long name; the point is what is on disk afterwards
    }
    final listed = await store.list();
    expect(
      listed.any((q) => q.number('model', 'floors', 0) == 4),
      isTrue,
      reason:
          'the design must still be readable, under $before or its new name',
    );
  });
}
