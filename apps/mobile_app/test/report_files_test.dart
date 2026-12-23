import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/report_files.dart';

// The list of what the app has exported: newest first, PDFs only, and nothing
// invented for a file it cannot read.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the list is the reports folder, newest first, PDFs only', () async {
    final root = Directory.systemTemp.createTempSync('astruct-files');
    final folder = await ReportFiles.folder(root: root);
    File('${folder.path}/older.pdf').writeAsBytesSync(List.filled(2048, 7));
    File('${folder.path}/newer.pdf').writeAsBytesSync(List.filled(4096, 7));
    File('${folder.path}/notes.txt').writeAsStringSync('not a report');
    // A timestamp far apart, so the order cannot be an accident of creation.
    File('${folder.path}/older.pdf')
        .setLastModifiedSync(DateTime(2026, 12, 21, 9, 0));
    File('${folder.path}/newer.pdf')
        .setLastModifiedSync(DateTime(2026, 12, 22, 9, 30));

    final files = await ReportFiles.list(root: root);
    expect(files.map((f) => f.name), ['newer.pdf', 'older.pdf']);
    expect(files.first.bytes, 4096);
    expect(files.first.modified, DateTime(2026, 12, 22, 9, 30));
    expect(files.first.path, endsWith('/reports/newer.pdf'));
    root.deleteSync(recursive: true);
  });

  test('an empty folder is an empty list, not an error', () async {
    final root = Directory.systemTemp.createTempSync('astruct-files-empty');
    final files = await ReportFiles.list(root: root);
    expect(files, isEmpty);
    // The folder itself is created on the way, so the first export has a home.
    expect(Directory('${root.path}/reports').existsSync(), isTrue);
    root.deleteSync(recursive: true);
  });
}
