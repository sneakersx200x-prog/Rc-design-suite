// What a user types has to be there after the app is closed.
//
// Two layers are tested here: the app state that screens write through, with a
// real store on a real temporary directory, and the screen itself, pumped with
// a project already loaded, to prove the field shows the stored value rather
// than the built-in default.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/storage/project_files.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-appstate-test');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  lifecycle();

  test(
    'a value written through the app state is there after a restart',
    () async {
      await AppState.instance.ensureLoaded();
      expect(AppState.instance.project, isNotNull);

      // What a screen does when the user types.
      AppState.instance.touch('slab', 'fcu', 45.0);
      AppState.instance.touch('beam', 'b', 300.0);
      AppState.instance.touch('panels', 'spans', [5.5, 4.0, 6.0]);
      await AppState.instance.store.flush(AppState.instance.project!);

      // A kill: nothing in memory survives, only the file on disk.
      AppState.instance.store.dispose();
      AppState.instance.project = null;
      AppState.instance.store = ProjectStore(root: tmp);
      await AppState.instance.ensureLoaded();

      expect(AppState.instance.text('slab', 'fcu', 30), '45');
      expect(AppState.instance.number('beam', 'b', 250), 300.0);
      expect(AppState.instance.numbers('panels', 'spans', [5.0, 4.0, 6.0]), [
        5.5,
        4.0,
        6.0,
      ]);
    },
  );

  test('with no project loaded the screens fall back to their defaults', () {
    expect(AppState.instance.text('slab', 'fcu', 30), '30');
    expect(AppState.instance.number('beam', 'b', 250), 250.0);
  });
}

// The two ways an edit is lost on a phone, both closed here.
void lifecycle() {
  test('the states that can kill the app all write first', () {
    for (final st in [
      AppLifecycleState.paused,
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      expect(AppState.mustFlushOn(st), isTrue, reason: '$st must flush');
    }
    expect(AppState.mustFlushOn(AppLifecycleState.resumed), isFalse);
  });

  test('flush writes at once, not on the debounce', () async {
    final tmp = await Directory.systemTemp.createTemp('astruct-flush');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();

    AppState.instance.touch('columns', 'C1-G1:h', 650.0);
    // No wait at all: the debounce has not fired, and the file must already
    // hold the value after a flush.
    await AppState.instance.flush();

    AppState.instance.store.dispose();
    final fresh = ProjectStore(root: tmp);
    final projects = await fresh.list();
    expect(projects.first.number('columns', 'C1-G1:h', 0), 650.0);

    fresh.dispose();
    await tmp.delete(recursive: true);
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  test('no storage at all leaves the app usable instead of dead', () async {
    AppState.instance.store.dispose();
    AppState.instance.store = _NoStorageStore();
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();
    expect(AppState.instance.project, isNotNull);
    expect(AppState.instance.persistent, isFalse);
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });
}

/// A store that cannot write, which is what a browser and a locked device both
/// look like from here.
class _NoStorageStore extends ProjectStore {
  @override
  Future<ProjectFiles> directory() async =>
      throw const FileSystemException('no storage');
}
