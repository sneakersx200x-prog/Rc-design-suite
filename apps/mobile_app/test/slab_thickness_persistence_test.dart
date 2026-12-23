// His words: he types a thickness, leaves the screen, comes back, and it is the
// old value. The field lived in the Panels tab as a constant, so the number he
// typed never reached the project. These tests hold the two halves that fix it:
// what the write path stores, and what a rebuilt field reads back.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-thickness');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'Thickness',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
      designLoadKnm2: 12.853,
    );
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  test(
    'a thickness typed on the panel list is written to the project',
    () async {
      expect(
        AppState.instance.text('slab', 'thickness', 140),
        '140',
        reason: 'the field starts at the model default',
      );
      AppState.instance.touch('slab', 'thickness', 200);
      await AppState.instance.flush();

      expect(AppState.instance.project!.modules['slab']!['thickness'], 200);
    },
  );

  test(
    'a field rebuilt after a leave and return reads the new number',
    () async {
      AppState.instance.touch('slab', 'thickness', 200);
      await AppState.instance.flush();

      // A fresh store over the same folder is what a rebuilt screen sees: the
      // field is initialised from exactly this call.
      final reopened = ProjectStore(docsRoot: docs);
      final saved = (await reopened.list()).single;
      reopened.dispose();
      AppState.instance.project = saved;

      expect(AppState.instance.text('slab', 'thickness', 140), '200');
    },
  );

  test('the number survives a cold start from the file on disk', () async {
    AppState.instance.touch('slab', 'thickness', 250);
    await AppState.instance.flush();

    final reopened = ProjectStore(docsRoot: docs);
    final saved = (await reopened.list()).single;
    reopened.dispose();
    expect(saved.modules['slab']!['thickness'], 250);
  });
}
