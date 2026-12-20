// Project storage: what a user types has to survive the app being closed and
// killed. These tests run against a real temporary directory, not a fake, so
// the atomic write and the rename are the ones the phone will use.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rc_design_suite_app/project_store.dart';

void main() {
  late Directory tmp;
  late ProjectStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-store-test');
    store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('a project is written to disk under its own name', () async {
    final p = await store.create('برج المعادي', sourceBuild: 'build311', sourceSha: 'abc123');
    p.setValue('slab', 'fcu', 35.0);
    await store.flush(p);

    final file = File('${tmp.path}/${p.fileName}');
    expect(await file.exists(), isTrue, reason: 'expected ${file.path}');
    expect(p.fileName, 'برج-المعادي.json');

    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    expect(json['schema'], kSchemaVersion);
    expect(json['name'], 'برج المعادي');
    expect((json['source'] as Map)['build'], 'build311');
    expect(((json['modules'] as Map)['slab'] as Map)['fcu'], 35.0);
  });

  test('a fresh store reads back what the last one wrote', () async {
    final p = await store.create('مشروع أ');
    p.setValue('beam', 'b', 300.0);
    p.setValue('panels', 'spans', [5.0, 4.5, 6.0]);
    await store.flush(p);

    final reopened = ProjectStore(root: tmp);
    final projects = await reopened.list();
    expect(projects.length, 1);
    expect(projects.single.name, 'مشروع أ');
    expect(projects.single.number('beam', 'b', 0), 300.0);
    expect(projects.single.numbers('panels', 'spans', []), [5.0, 4.5, 6.0]);
    reopened.dispose();
  });

  test('several projects coexist and the list is newest first', () async {
    final a = await store.create('مشروع أ');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final b = await store.create('مشروع ب');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final c = await store.create('مشروع ج');
    for (final p in [a, b, c]) {
      await store.flush(p);
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final names = (await store.list()).map((e) => e.name).toList();
    expect(names.first, 'مشروع ج');
    expect(names.length, 3);
  });

  test('saving leaves no temp file behind', () async {
    final p = await store.create('مشروع');
    p.setValue('slab', 'fy', 420.0);
    await store.flush(p);
    final leftovers = tmp
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });

  test('rename moves the file and keeps the data', () async {
    final p = await store.create('قديم');
    p.setValue('slab', 'cover', 25.0);
    await store.flush(p);
    final before = File('${tmp.path}/${p.fileName}');
    expect(await before.exists(), isTrue);

    await store.rename(p, 'جديد');
    expect(await before.exists(), isFalse);
    expect(await File('${tmp.path}/${p.fileName}').exists(), isTrue);

    final reopened = ProjectStore(root: tmp);
    final one = (await reopened.list()).single;
    expect(one.name, 'جديد');
    expect(one.number('slab', 'cover', 0), 25.0);
    reopened.dispose();
  });

  test('duplicate copies the values and leaves the original alone', () async {
    final p = await store.create('أصل');
    p.setValue('beam', 't', 600.0);
    await store.flush(p);
    final copy = await store.duplicate(p, 'نسخة');
    expect(copy.number('beam', 't', 0), 600.0);
    copy.setValue('beam', 't', 700.0);
    await store.flush(copy);
    expect(p.number('beam', 't', 0), 600.0);
    expect((await store.list()).length, 2);
  });

  test('delete removes the file', () async {
    final p = await store.create('مؤقت');
    await store.flush(p);
    await store.delete(p);
    expect(await store.list(), isEmpty);
  });

  test('a file from a newer schema is refused, not guessed at', () async {
    final file = File('${tmp.path}/future.json');
    await file.writeAsString(jsonEncode({
      'schema': kSchemaVersion + 1,
      'name': 'مستقبلي',
      'modules': {},
    }));
    final projects = await store.list();
    expect(projects, isEmpty, reason: 'a future schema must not be read as if it were current');
  });

  test('a corrupt file does not take the list down', () async {
    await store.create('سليم');
    await File('${tmp.path}/broken.json').writeAsString('{not json');
    final projects = await store.list();
    expect(projects.length, 1);
    expect(projects.single.name, 'سليم');
  });

  test('a name with slashes still produces one safe file', () async {
    final p = await store.create('مشروع/2026 \\ تجربة');
    await store.flush(p);
    final files = tmp.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    expect(files.length, 1);
    expect(p.fileName.contains('/'), isFalse);
  });
}
