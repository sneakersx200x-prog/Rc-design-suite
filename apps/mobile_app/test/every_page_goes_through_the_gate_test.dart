import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The gate is worth what it covers. Every path in the app that writes a file to
// the phone is one of the two guarded actions; a new one that writes bytes on
// its own would be a page that leaves the app without asking whether a project
// is open. This test walks the source and fails when one appears.

void main() {
  test('only the two guarded actions write a file', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);

    final writers = <String>[];
    for (final f in files) {
      final source = f.readAsStringSync();
      final writes =
          source.contains('writeAsBytes') ||
          source.contains('writeAsString') ||
          source.contains('openWrite(');
      if (!writes) continue;
      // The two actions that make a file, and the store that keeps the project.
      final allowed =
          f.path.endsWith('report/report_action.dart') ||
          f.path.endsWith('dxf/dxf_action.dart') ||
          f.path.contains('project_store') ||
          f.path.contains('storage/') ||
          // Not pages, and not a design: app_settings keeps the theme and the
          // language in one small file of its own, the updater writes the APK it
          // downloaded, and its check log says when it last looked and what it
          // found. None is a sheet that leaves the app.
          f.path.endsWith('app_settings.dart') ||
          f.path.endsWith('update/apk_download_io.dart') ||
          f.path.endsWith('update/check_log.dart') ||
          // eval/workbook_source.dart: copies his workbook into a temp folder so
          // the eval harness can read it. It is his own file, moved, not a page
          // the app makes; nothing in it is a design the app produced.
          f.path.endsWith('eval/workbook_source.dart') ||
      if (!allowed) writers.add(f.path);
    }
    expect(
      writers,
      isEmpty,
      reason:
          'these files write a file without the no-project gate: $writers. '
          'A page or a drawing goes through ReportAction.save or '
          'DxfAction.save, which refuse when nothing is open.',
    );
  });

  test('both guarded actions refuse with no project', () {
    for (final path in [
      'lib/report/report_action.dart',
      'lib/dxf/dxf_action.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, contains('requireProject'), reason: path);
      expect(
        source,
        contains('AppState.instance.project == null'),
        reason: '$path must ask the state, not a flag the caller brings',
      );
    }
  });

  test('every export button shows the dialog with a way forward', () {
    for (final path in [
      'lib/report/export_button.dart',
      'lib/dxf/dxf_export_button.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, contains('showExportFailure'), reason: path);
    }
  });
}
