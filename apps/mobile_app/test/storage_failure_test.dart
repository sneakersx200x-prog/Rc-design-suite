import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';

// A failure has to say where it happened. Three defects cost five rounds
// because the app fell back to memory and to nothing, silently; these tests
// hold the words the screen now prints.

void main() {
  test(
    'a report that cannot make its folder names the step and the path',
    () async {
      final tmp = Directory.systemTemp.createTempSync('astruct-fail');
      // A file where the folder should be: creating a directory under it fails.
      final blocker = File('${tmp.path}/blocked')..writeAsStringSync('x');
      Object? caught;
      try {
        await ReportAction.save(
          // Skips the no-project gate on purpose: this test builds the page itself.
          requireProject: false,
          fileName: 'test.pdf',
          build: () async => List<int>.filled(32, 7),
          share: false,
          directory: Directory('${blocker.path}/nope'),
        );
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<ReportFailure>());
      final f = caught as ReportFailure;
      expect(f.step, 'making the reports folder');
      expect(f.path, contains('blocked'));
      expect(f.toString(), contains('making the reports folder'));
      expect(f.toString(), contains(f.path));
      tmp.deleteSync(recursive: true);
    },
  );

  test(
    'a report whose page will not build says so before touching a folder',
    () async {
      Object? caught;
      try {
        await ReportAction.save(
          // Skips the no-project gate on purpose: this test builds the page itself.
          requireProject: false,
          fileName: 'test.pdf',
          build: () async => throw StateError('no font'),
          share: false,
          directory: Directory.systemTemp,
        );
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<ReportFailure>());
      expect((caught as ReportFailure).step, 'building the page');
      expect(caught.toString(), contains('no font'));
    },
  );

  test(
    'a store that cannot reach its folder reports the step and the path',
    () async {
      final tmp = Directory.systemTemp.createTempSync('astruct-store-fail');
      final blocker = File('${tmp.path}/not-a-folder')..writeAsStringSync('x');
      final store = ProjectStore(docsRoot: Directory('${blocker.path}/child'));
      Object? caught;
      try {
        await store.directory();
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<StorageFailure>());
      expect((caught as StorageFailure).path, contains('not-a-folder'));
      expect(caught.toString(), contains('open the projects folder'));
      store.dispose();
      tmp.deleteSync(recursive: true);
    },
  );

  testWidgets('the home page prints the storage failure on screen', (
    tester,
  ) async {
    const message =
        'Could not open the app folder: StorageFailure(open the '
        'projects folder): /data/user/0/app/projects: FileSystemException';
    AppState.instance.storageError = message;
    AppState.instance.persistent = false;
    await tester.pumpWidget(const MaterialApp(home: HomePremium()));
    await tester.pump();
    // The banner is a sentence in the reader's language, and the platform's own
    // words sit behind the toggle. The test opens it, which is what a man does
    // when he wants the detail.
    await tester.tap(find.textContaining('What exactly failed'));
    await tester.pump();
    expect(find.textContaining('open the projects folder'), findsOneWidget);
    expect(find.textContaining('/data/user/0/app/projects'), findsOneWidget);
    AppState.instance.storageError = null;
    AppState.instance.persistent = true;
  });
}
