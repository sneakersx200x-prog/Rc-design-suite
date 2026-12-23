import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// Renaming and deleting, at the layer the screens call.
//
// He reported the app closing when he renamed or deleted a project. The screen
// is only the last reader of this state, so the state is what is tested here:
// plain functions, no widgets, no pumping, nothing that can hang. If these hold,
// the screen above them is display.

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-state-ops');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  test(
    'renaming the open project changes the name in the state and on disk',
    () async {
      final p = await AppState.instance.store.create('مشروع جديد');
      await AppState.instance.store.flush(p);
      AppState.instance.project = p;

      await AppState.instance.renameProject(p, 'فيلا زهراء');

      expect(AppState.instance.project?.name, 'فيلا زهراء');
      final listed = await ProjectStore(root: tmp).list();
      expect(listed.map((e) => e.name), contains('فيلا زهراء'));
      expect(listed.map((e) => e.name), isNot(contains('مشروع جديد')));
    },
  );

  test(
    'a name that is only spaces is refused, and nothing is written',
    () async {
      final p = await AppState.instance.store.create('مشروع جديد');
      await AppState.instance.store.flush(p);
      AppState.instance.project = p;

      await expectLater(
        AppState.instance.renameProject(p, '   '),
        throwsA(isA<StorageFailure>()),
      );
      expect(AppState.instance.project?.name, 'مشروع جديد');
      final listed = await ProjectStore(root: tmp).list();
      expect(listed.map((e) => e.name), contains('مشروع جديد'));
    },
  );

  test('deleting the open project clears it from the state', () async {
    final p = await AppState.instance.store.create('مشروع وحيد');
    await AppState.instance.store.flush(p);
    AppState.instance.project = p;

    await AppState.instance.deleteProject(p);

    expect(
      AppState.instance.project,
      isNull,
      reason: 'the open project is still held after its file was removed',
    );
    final listed = await ProjectStore(root: tmp).list();
    expect(listed, isEmpty, reason: 'the only project is still listed');
  });

  test('deleting one project leaves the open one alone', () async {
    final keep = await AppState.instance.store.create('يفضل');
    final drop = await AppState.instance.store.create('يتشال');
    await AppState.instance.store.flush(keep);
    await AppState.instance.store.flush(drop);
    AppState.instance.project = keep;

    await AppState.instance.deleteProject(drop);

    expect(AppState.instance.project?.name, 'يفضل');
    final listed = await ProjectStore(root: tmp).list();
    expect(listed.map((e) => e.name), ['يفضل']);
  });
}
