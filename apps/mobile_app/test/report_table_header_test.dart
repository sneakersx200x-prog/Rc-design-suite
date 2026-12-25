// One rule: a sheet that prints column labels on its first page must print
// them on every page it spans. A sheet with no column labels - a cover, a
// calculation, a drawing - is not held to it, and the test says which sheets
// those are rather than inventing a header for them.
//
// Does every sheet that runs past one page carry its column names onto the
// next page?
//
// A table that continues without its header row asks the reader to reconstruct
// the columns from memory, and on a bar schedule that is where a T16 becomes a
// T8. The shell prints the sheet's own header row again on every continuation
// page, and this walks the whole set to say, sheet by sheet, which ones have a
// header row to repeat and whether it is there on every page of that sheet.
//
// The demo project fits one page per sheet, so the multi-page branch of this
// test has nothing to bite on until a sheet overflows: the per-sheet overflow
// tests (schedule_overflow_test for BARS BY MEMBER) hold the same invariant on
// a model built to run over, and each table sheet adds its own as it is done.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

/// The words a table's column names are made of, on any sheet in this set.
const _labels = [
  'Mark',
  'Member',
  'Section',
  'Bottom',
  'Top',
  'Stirrups',
  'kg',
  'Item',
  'Description',
  'Qty',
  'Rate',
  'Amount',
  'Dia',
  'Spacing',
  'Layer',
  'No.',
];

/// A header row is a line that names three or more columns at once. A body row
/// that happens to hold one of these words does not qualify.
bool _hasHeader(String page) {
  for (final line in page.split('\n')) {
    var hits = 0;
    for (final l in _labels) {
      if (line.contains(l)) hits++;
    }
    if (hits >= 3) return true;
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-hdr');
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

  test('every sheet that spans pages repeats its column header', () async {
    final set = appSet(date: DateTime(2026, 12, 25));
    final saved = await ReportAction.save(
      requireProject: false,
      fileName: appSetFileName(),
      directory: tmp,
      share: false,
      build: () => set.build(),
    );
    final text = Process.runSync('pdftotext', [
      '-layout',
      saved.path,
      '-',
    ]).stdout.toString();
    final pages = text.split('\f').where((p) => p.trim().isNotEmpty).toList();
    expect(pages.length, set.sheetCount);

    final order = <(String, int)>[
      ('cover', 1),
      for (final m in set.members) (m.title, m.count),
    ];
    var at = 0;
    final withoutHeader = <String>[];
    for (final (title, count) in order) {
      if (count == 0) {
        // ignore: avoid_print
        print('$title · no sheet in this set');
        continue;
      }
      final slice = pages.sublist(at, at + count);
      at += count;
      final headers = [for (final p in slice) _hasHeader(p)];
      if (!headers.first) withoutHeader.add(title);
      // ignore: avoid_print
      print(
        '$title · $count sheet(s) · header on '
        '${headers.where((h) => h).length}',
      );
      if (count > 1) {
        expect(
          headers.every((h) => h == headers.first),
          isTrue,
          reason:
              '$title spans $count sheets; a sheet that labels its columns '
              'on the first page must label them on every page: $headers',
        );
      }
    }
    // ignore: avoid_print
    print('sheets with no header row today: ${withoutHeader.join(" · ")}');
  });
}
