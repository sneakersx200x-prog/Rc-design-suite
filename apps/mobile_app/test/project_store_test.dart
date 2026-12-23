// Project storage: what a user types has to survive the app being closed and
// killed. These tests run against a real temporary directory, not a fake, so
// the atomic write and the rename are the ones the phone will use.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/project_store.dart';

void main() {
  folderRenameTests();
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

  test('a project is written to disk under its own id, not its name', () async {
    final p = await store.create(
      'برج المعادي',
      sourceBuild: 'build311',
      sourceSha: 'abc123',
    );
    p.setValue('slab', 'fcu', 35.0);
    await store.flush(p);

    final file = File('${tmp.path}/${p.fileName}');
    expect(await file.exists(), isTrue, reason: 'expected ${file.path}');
    // The file carries the project's id. A name is a label the engineer edits,
    // and a file named after it moves and collides every time he renames.
    expect(p.fileName, '${p.id}.json');
    expect(p.fileName, isNot('برج-المعادي.json'));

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
    // A rename is a label change: the file is named after the id, so it stays
    // where it is and keeps its name. Nothing is moved and nothing is copied.
    expect(await before.exists(), isTrue);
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
    await file.writeAsString(
      jsonEncode({
        'schema': kSchemaVersion + 1,
        'name': 'مستقبلي',
        'modules': {},
      }),
    );
    final projects = await store.list();
    expect(
      projects,
      isEmpty,
      reason: 'a future schema must not be read as if it were current',
    );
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
    final files = tmp
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(files.length, 1);
    expect(p.fileName.contains('/'), isFalse);
  });
}

// The folder rename. Every one of these tests starts from a tree that looks
// like a phone that has run the old build: projects in mansha-projects. What
// matters in all of them is that nothing the user saved can disappear.
void folderRenameTests() {
  late Directory docs;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-rename-test');
  });

  tearDown(() async {
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  /// Two projects written the way the old build wrote them.
  Future<List<String>> seedOldFolder() async {
    final old = Directory('${docs.path}/mansha-projects');
    await old.create(recursive: true);
    final writer = ProjectStore(root: old);
    final a = await writer.create('برج المعادي', sourceBuild: 'build311');
    a.setValue('slab', 'fcu', 35.0);
    await writer.flush(a);
    final b = await writer.create('Tower B', sourceBuild: 'build374');
    b.setValue('column', 'fcu', 30.0);
    await writer.flush(b);
    writer.dispose();
    return [a.fileName, b.fileName];
  }

  test('a phone with projects in the old folder finds them in the new one', () async {
    final names = await seedOldFolder();
    final store = ProjectStore(docsRoot: docs);
    final listed = await store.list();
    store.dispose();

    // The files are named after the ids now, so a migrated project's file name
    // is its own id, not the name it was written under in the old folder.
    expect(listed.length, names.length);
    for (final p in listed) {
      expect(
        await File('${docs.path}/astruct-projects/${p.fileName}').exists(),
        isTrue,
        reason: 'expected ${p.fileName} carried across',
      );
    }
    expect(
      listed.firstWhere((p) => p.name == 'برج المعادي').modules['slab']!['fcu'],
      35.0,
    );

    final next = Directory('${docs.path}/astruct-projects');
    for (final n in names) {
      expect(
        await File('${next.path}/$n').exists(),
        isTrue,
        reason: 'expected $n carried across',
      );
    }
    // The old folder is still whole: a defect here costs nothing.
    final old = Directory('${docs.path}/mansha-projects');
    for (final n in names) {
      expect(
        await File('${old.path}/$n').exists(),
        isTrue,
        reason: 'expected $n left in place',
      );
    }
    expect(await File('${next.path}/$kMigrationMarker').exists(), isTrue);
    expect(store.folderName, kProjectsFolder);
  });

  test(
    'a project already in the new folder is not overwritten by an older copy',
    () async {
      await seedOldFolder();
      // The move happens once, on the first launch after the update.
      final first = ProjectStore(docsRoot: docs);
      final moved = await first.list();
      first.dispose();

      // He goes on editing the project after it moved. The file is named after
      // the id, so this is the file the app itself would write.
      final target = moved.first;
      final newer = File('${docs.path}/astruct-projects/${target.fileName}')
        ..writeAsStringSync(
          jsonEncode({
            'schema': kSchemaVersion,
            'id': target.id,
            'name': target.name,
            'engine': 99,
            'modified': DateTime.now().toIso8601String(),
            'modules': {
              'slab': {'fcu': 40.0},
            },
          }),
        );

      final store = ProjectStore(docsRoot: docs);
      final listed = await store.list();
      store.dispose();

      expect(listed.length, moved.length);
      final kept = listed.firstWhere((p) => p.fileName == target.fileName);
      expect(
        kept.modules['slab']!['fcu'],
        40.0,
        reason: 'the newer copy must win',
      );
      expect(newer.readAsStringSync().contains('40.0'), isTrue);
    },
  );

  test('a fresh install with no old folder works in the new one', () async {
    final store = ProjectStore(docsRoot: docs);
    final p = await store.create('First', sourceBuild: 'build407');
    final listed = await store.list();
    store.dispose();

    expect(listed.single.name, 'First');
    expect(
      await File('${docs.path}/astruct-projects/${p.fileName}').exists(),
      isTrue,
    );
    expect(await Directory('${docs.path}/mansha-projects').exists(), isFalse);
  });

  test('a copy that cannot be read back is not trusted: the old folder keeps working', () async {
    await seedOldFolder();
    // A project the copy cannot land: its name is taken in the new folder by
    // something that is not a file, which is the shape of a real failure.
    await Directory('${docs.path}/astruct-projects/broken.json')
        .create(recursive: true);
    await File('${docs.path}/mansha-projects/broken.json')
        .writeAsString('{"name":"broken"}');

    final store = ProjectStore(docsRoot: docs);
    final listed = await store.list();
    store.dispose();

    expect(
      store.folderName,
      kLegacyProjectsFolder,
      reason: 'the store must stay on the folder it can read',
    );
    expect(listed, isNotEmpty);
    expect(
      await File('${docs.path}/astruct-projects/$kMigrationMarker').exists(),
      isFalse,
    );
  });
}
