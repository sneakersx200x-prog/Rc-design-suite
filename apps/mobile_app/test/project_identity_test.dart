// A project's identity is its own, and a rename or a delete survives a reload.
//
// The identity used to be the name the engineer typed: a rename moved the file,
// a rename whose old file could not be removed left the project listed twice -
// once under each name - and a delete had to work out which file a project was
// from the name it happened to be showing.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/project_store.dart';

void main() {
  late Directory tmp;
  late ProjectStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-identity');
    store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'a project keeps its file when it is renamed, and the new name is on disk',
    () async {
      final p = await store.create('مشروع أول');
      final file = p.fileName;
      await store.rename(p, 'اسم تاني');

      expect(p.fileName, file, reason: 'a rename is a label, not a move');

      // A fresh store over the same folder is what a relaunch is.
      final reopened = ProjectStore(root: tmp);
      addTearDown(reopened.dispose);
      final listed = await reopened.list();
      expect(listed.map((x) => x.name), contains('اسم تاني'));
      expect(listed.map((x) => x.name), isNot(contains('مشروع أول')));
      expect(listed, hasLength(1), reason: 'one project, not two');
    },
  );

  test(
    'a deleted project is gone after a reload, and the others stay',
    () async {
      final a = await store.create('واحد');
      final b = await store.create('اتنين');
      await store.delete(a);

      final reopened = ProjectStore(root: tmp);
      addTearDown(reopened.dispose);
      final listed = await reopened.list();
      expect(listed.map((x) => x.name), equals(['اتنين']));
      expect(listed.map((x) => x.id), equals([b.id]));
    },
  );

  test(
    'a file written before ids existed is migrated once, and not twice',
    () async {
      // The old shape: a file named after the project, no id inside.
      final legacy = {
        'schema': kSchemaVersion,
        'engine': kEngineVersion,
        'name': 'مشروع قديم',
        'created': DateTime(2026, 12, 1).toIso8601String(),
        'modified': DateTime(2026, 12, 1).toIso8601String(),
        'modules': <String, dynamic>{},
      };
      File('${tmp.path}/مشروع-قديم.json').writeAsStringSync(jsonEncode(legacy));

      final listed = await store.list();
      expect(listed, hasLength(1));
      final p = listed.single;
      expect(p.name, 'مشروع قديم');
      expect(p.id, isNotEmpty);

      final files = Directory(tmp.path)
          .listSync()
          .map((f) => f.uri.pathSegments.last)
          .toList();
      expect(files, contains('${p.id}.json'), reason: 'written under its id');
      expect(
        files.where((f) => f.endsWith('.json')).length,
        1,
        reason: 'the old name is removed, not left beside the new file',
      );

      // Reading again finds one project, not two.
      final again = ProjectStore(root: tmp);
      addTearDown(again.dispose);
      expect(await again.list(), hasLength(1));
    },
  );
}
