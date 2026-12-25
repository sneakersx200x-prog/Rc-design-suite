import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// A rename is a label on a project, not a move. These hold the four things the
// phone can show him: an Arabic name that survives a restart, an empty name that
// changes nothing, a name that does not take the file with it, and a rename of
// the project that is open.

void main() {
  late Directory dir;
  late ProjectStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astruct-rename');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('an Arabic name is the name, and it is still there after a restart', () async {
    final p = await store.create('مشروع جديد');
    final renamed = await store.rename(p, 'فيلا الزهراء');
    expect(renamed.name, 'فيلا الزهراء');

    // A restart: a new store over the same folder, reading what is on the disk.
    final again = await ProjectStore(root: dir).list();
    final found = again.where((e) => e.id == p.id).toList();
    expect(found, hasLength(1));
    expect(
      found.single.name,
      'فيلا الزهراء',
      reason: 'the Arabic name did not survive the round trip to disk',
    );
  });

  test('the file does not move, and no second file appears', () async {
    final p = await store.create('first');
    final before = p.fileName;
    await store.rename(p, 'second');
    expect(p.fileName, before, reason: 'a rename moved the project file');

    final onDisk = (await dir.list().toList())
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.json'))
        .toList();
    expect(onDisk, [
      before,
    ], reason: 'a rename left a second file for one project');
  });

  test('an empty name is refused and the old name stays', () async {
    final p = await store.create('first');
    await expectLater(store.rename(p, '   '), throwsA(isA<StorageFailure>()));
    expect(p.name, 'first');

    final again = await ProjectStore(root: dir).list();
    expect(again.single.name, 'first');
  });

  test('a name is trimmed, not kept with its spaces', () async {
    final p = await store.create('first');
    await store.rename(p, '  فيلا  ');
    expect(p.name, 'فيلا');
    final again = await ProjectStore(root: dir).list();
    expect(again.single.name, 'فيلا');
  });

  test(
    'renaming the open project keeps it open and saves the new name',
    () async {
      final p = await store.create('first');
      AppState.instance.project = p;
      final renamed = await AppState.instance.renameProject(p, 'فيلا الزهراء');
      expect(
        identical(AppState.instance.project, renamed),
        isTrue,
        reason: 'the open project was replaced by the rename',
      );
      expect(AppState.instance.project!.name, 'فيلا الزهراء');
      final again = await ProjectStore(root: dir).list();
      expect(again.single.name, 'فيلا الزهراء');
    },
  );
}
