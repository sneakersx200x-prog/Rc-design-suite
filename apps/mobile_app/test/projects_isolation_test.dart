import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// The promise made to him in his own words: any edit he types stays as it is.
// Two projects, one input each, and neither value may move or leak.

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-projects');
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
    'an input survives a force close, and a second project does not touch it',
    () async {
      // First launch: the app makes its own project.
      await AppState.instance.ensureLoaded();
      // First launch makes its own project and seeds his building beside it
      // (dfa1a14), so the count here is not a fixed number: what the test needs
      // is that creating a second project adds exactly one and touches nothing.
      final seeded = (await AppState.instance.store.list()).length;
      final first = AppState.instance.project!;
      await AppState.instance.store.rename(first, 'عمارة أ');
      AppState.instance.touch('columns', 'C1-G1:h', 650.0);
      AppState.instance.touch('slab', 'fcu', 35.0);
      await AppState.instance.flush();

      // Force close: everything in memory goes, only the files remain.
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      AppState.instance.project = null;
      await AppState.instance.ensureLoaded();
      expect(AppState.instance.projectName, 'عمارة أ');
      expect(
        AppState.instance.number('columns', 'C1-G1:h', 0),
        650.0,
        reason: 'the column he typed must come back after a force close',
      );
      expect(AppState.instance.number('slab', 'fcu', 0), 35.0);

      // A second project with different numbers.
      final second = await AppState.instance.createProject(
        name: 'عمارة ب',
        xSpans: [4.0, 4.0],
        ySpans: [5.0],
        floors: 3,
        storeyHeightM: 3.0,
        designLoadKnm2: 12.0,
      );
      AppState.instance.touch('columns', 'C1-G1:h', 400.0);
      await AppState.instance.flush();

      // Back to the first, through a restart, and it is untouched.
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      AppState.instance.project = null;
      final projects = await AppState.instance.store.list();
      expect(projects.length, seeded + 1);
      final back = projects.firstWhere((p) => p.name == 'عمارة أ');
      AppState.instance.store.setActive(back);
      AppState.instance.project = back;
      expect(
        back.number('columns', 'C1-G1:h', 0),
        650.0,
        reason: 'the second project must not leak into the first',
      );
      expect(back.number('slab', 'fcu', 0), 35.0);

      final other = projects.firstWhere((p) => p.name == 'عمارة ب');
      expect(other.number('columns', 'C1-G1:h', 0), 400.0);
      expect(
        other.number('slab', 'fcu', 0),
        0.0,
        reason: 'the first project must not leak into the second',
      );

      // A copy is a copy of the inputs, not a reference to them.
      final copy = await AppState.instance.store.duplicate(
        back,
        'عمارة أ - نسخة',
      );
      expect(copy.number('columns', 'C1-G1:h', 0), 650.0);
      copy.setValue('columns', 'C1-G1:h', 999.0);
      await AppState.instance.store.flush(copy);
      expect(
        back.number('columns', 'C1-G1:h', 0),
        650.0,
        reason: 'editing the copy must not edit the original',
      );
      expect(second.name, 'عمارة ب');
    },
  );

  engineTag();

  test('a project saved by a newer model is refused, not guessed at', () async {
    await AppState.instance.ensureLoaded();
    final p = AppState.instance.project!;
    AppState.instance.touch('slab', 'fcu', 40.0);
    await AppState.instance.flush();
    final file = File('${tmp.path}/${p.fileName}');
    // Decoded, not string-replaced: the file is compact and a replace that
    // assumed a space would leave the version where it was, so the test would
    // pass without testing anything.
    final newer = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    newer['schema'] = kSchemaVersion + 1;
    file.writeAsStringSync(jsonEncode(newer));
    final reopened = ProjectStore(root: tmp);
    final list = await reopened.list();
    expect(
      list.where((x) => x.name == p.name),
      isEmpty,
      reason: 'a file from a newer model must not load as if it were known',
    );
    reopened.dispose();
  });
}

// A project saved by an older model opens, and says so.
void engineTag() {
  test(
    'a project from an older model is flagged, not silently current',
    () async {
      final tmp = await Directory.systemTemp.createTemp('astruct-engine');
      final store = ProjectStore(root: tmp);
      final p = await store.create('قديم');
      p.setValue('slab', 'fcu', 30.0);
      await store.flush(p);
      final f = File('${tmp.path}/${p.fileName}');
      // The file is written compact, so the edit goes through the decoded map
      // rather than through a string that assumed a space after the colon.
      final older = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      older['engine'] = kEngineVersion - 1;
      f.writeAsStringSync(jsonEncode(older));
      final reopened = ProjectStore(root: tmp);
      final list = await reopened.list();
      expect(list, hasLength(1));
      expect(list.first.fromOlderEngine, isTrue);
      expect(
        list.first.number('slab', 'fcu', 0),
        30.0,
        reason: 'the numbers are still his, and still readable',
      );
      reopened.dispose();
      store.dispose();
      await tmp.delete(recursive: true);
    },
  );
}
