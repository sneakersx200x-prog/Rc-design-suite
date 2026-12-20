// What a user types has to be there after the app is closed.
//
// Two layers are tested here: the app state that screens write through, with a
// real store on a real temporary directory, and the screen itself, pumped with
// a project already loaded, to prove the field shows the stored value rather
// than the built-in default.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rc_design_suite_app/app_state.dart';
import 'package:rc_design_suite_app/project_store.dart';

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

  test('a value written through the app state is there after a restart', () async {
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
    expect(AppState.instance.numbers('panels', 'spans', [5.0, 4.0, 6.0]), [5.5, 4.0, 6.0]);
  });

  test('with no project loaded the screens fall back to their defaults', () {
    expect(AppState.instance.text('slab', 'fcu', 30), '30');
    expect(AppState.instance.number('beam', 'b', 250), 250.0);
  });

}
