import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/his_project.dart';
import 'package:astruct/project_store.dart';

// His building is seeded once, beside the demo, and seeding it must not take
// the app off the project it opened with. Both have to stay reachable: the demo
// is what the screens were built on, and his is the building he will look at.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('astruct-seed');
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  test('his building appears beside the demo, and the demo stays', () async {
    await AppState.instance.ensureLoaded();
    final names = (await AppState.instance.store.list())
        .map((p) => p.name)
        .toList();
    expect(names, contains(hisProjectName));
    expect(names.length, greaterThanOrEqualTo(2));
    expect(
      names.where((n) => n == hisProjectName).length,
      1,
      reason: 'seeded once, not once per launch',
    );
    // The app still opened on the project it would have opened on.
    expect(AppState.instance.project?.name, isNot(hisProjectName));
  });

  test('his project carries his grid and his workbook, not the demo', () async {
    await AppState.instance.ensureLoaded();
    final his = (await AppState.instance.store.list()).firstWhere(
      (p) => p.name == hisProjectName,
    );
    expect(his.numbers('model', 'xSpans', const []), const [5, 5, 5]);
    expect(his.numbers('model', 'ySpans', const []), const [6, 6]);
    expect(his.number('model', 'floors', 0), 5);
    expect(his.number('model', 'storeyHeightM', 0), closeTo(3.1, 1e-9));
    expect(his.number('model', 'designLoadKnm2', 0), closeTo(12.853, 0.001));
    expect(his.sourceBuild, hisWorkbookBuild);
    expect(his.sourceSha, hisWorkbookSha);
  });

  test('a second launch does not seed a second copy', () async {
    await AppState.instance.ensureLoaded();
    final first = (await AppState.instance.store.list()).length;
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();
    final second = (await AppState.instance.store.list()).length;
    expect(second, first);
  });
}
