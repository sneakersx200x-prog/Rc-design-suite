// What his workbook costs in memory when it is opened.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/eval/xlsx_workbook.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('workbook memory', () async {
    const path = '/downloads/b498-153735a0-353aeb56.xlsx';
    if (!File(path).existsSync()) {
      markTestSkipped('his workbook is not on this machine');
      return;
    }
    final rss0 = ProcessInfo.currentRss;
    final sw = Stopwatch()..start();
    final book = XlsxWorkbook.fromBytes(File(path).readAsBytesSync());
    final openMs = sw.elapsedMilliseconds;
    final rss1 = ProcessInfo.currentRss;
    final cells = book.sheets.values.fold<int>(0, (a, s) => a + s.length);
    final rss2 = ProcessInfo.currentRss;

    // ignore: avoid_print
    print(
      'WBMEM rss0=${rss0 ~/ 1024}KB afterOpen=${rss1 ~/ 1024}KB '
      'afterCells=${rss2 ~/ 1024}KB openMs=$openMs sheets=${book.sheets.length} '
      'cells=$cells fileBytes=${File(path).lengthSync()}',
    );
  });
}
