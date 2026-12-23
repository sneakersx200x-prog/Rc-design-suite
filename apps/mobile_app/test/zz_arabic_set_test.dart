@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

// Writes the set for a project with an Arabic name, so the page can be looked
// at: the project name and the Arabic sentence have to print joined and in the
// right order.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set for an Arabic project name', () async {
    final tmp = await Directory.systemTemp.createTemp('astruct-ar-set');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    addTearDown(() async {
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore();
      AppState.instance.project = null;
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    await AppState.instance.ensureLoaded();
    await AppState.instance.createProject(
      name: 'فيلا زهراء المعادي',
      xSpans: const [4.0, 6.5, 5.25],
      ySpans: const [7.0, 5.5],
      floors: 6,
      storeyHeightM: 3.2,
      designLoadKnm2: 12.853,
    );

    final set = appSet(date: DateTime(2026, 12, 22));
    final saved = await ReportAction.save(
      // Skips the no-project gate on purpose: this test builds the page itself.
      requireProject: false,
      fileName: 'Design report - arabic.pdf',
      // /downloads when it exists, a temp directory when it does not: this
      // writes a file for a person to open, and a machine without the folder
      // must not fail on the path.
      directory: Directory('/downloads').existsSync()
          ? Directory('/downloads')
          : Directory.systemTemp.createTempSync('astruct-set'),
      share: false,
      build: () => set.build(),
    );
    // ignore: avoid_print
    print('WROTE ${saved.path}');
    expect(File(saved.path).existsSync(), isTrue);
  });
}
