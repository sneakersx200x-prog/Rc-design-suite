@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

// Writes the set the Reports module makes, so a page of it can be looked at.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set, written to /downloads for inspection', () async {
    final tmp = await Directory.systemTemp.createTemp('astruct-sample');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    addTearDown(() async {
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore();
      AppState.instance.project = null;
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final set = appSet(date: DateTime(2026, 12, 22));
    final saved = await ReportAction.save(
        // Skips the no-project gate on purpose: this test builds the page itself.
        requireProject: false,
      fileName: 'Design report - sample.pdf',
      directory: Directory('/downloads'),
      share: false,
      build: () => set.build(),
    );
    // ignore: avoid_print
    print('WROTE ${saved.path} sheets=${set.sheetCount}');
    expect(File(saved.path).existsSync(), isTrue);
  });
}
