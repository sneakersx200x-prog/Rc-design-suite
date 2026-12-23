// What opening his workbook costs now: the names only, then one sheet.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/xlsx_workbook.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('workbook open memory', () async {
    const path = '/downloads/b498-153735a0-353aeb56.xlsx';
    if (!File(path).existsSync()) {
      markTestSkipped('his workbook is not on this machine');
      return;
    }
    final rss0 = ProcessInfo.currentRss;

    final sw = Stopwatch()..start();
    final names = await XlsxWorkbook.namesOnly(path);
    final openMs = sw.elapsedMilliseconds;
    final rss1 = ProcessInfo.currentRss;

    sw.reset();
    final slabs = await XlsxWorkbook.load(path, only: {'Chart'});
    final sheetMs = sw.elapsedMilliseconds;
    final rss2 = ProcessInfo.currentRss;

    final cells = slabs.sheets.values.fold<int>(0, (a, s) => a + s.length);

    // ignore: avoid_print
    print(
      'WBOPEN rss0=${rss0 ~/ 1024}KB afterNames=${rss1 ~/ 1024}KB '
      'afterSheet=${rss2 ~/ 1024}KB namesMs=$openMs sheetMs=$sheetMs '
      'definedNames=${names.names.length} sheetCells=$cells',
    );
  });
}
