// The column splice, from his own schedule.
//
// b499n computes a lap at every casting joint: Schedules rows 41 to 64 carry the
// group code in column A, the main-bar call in column E and the lap in column J.
// All twenty-four rows now read 1040 mm, and the sheet's own quantity counts two
// laps a bar, so the sheet's total is two laps a bar and not one.
//
// This reads those cells. Nothing here reads the workbook compiled into the
// build: no file open means no read, and the row falls back to saying so.

import 'eval/value.dart';
import 'eval/workbook_service.dart';

/// The sheet the column rows live on.
const String columnScheduleSheetName = 'جداول التسليح Schedules';

/// The rows the column block occupies, as b499n prints it.
const int columnScheduleFirstRow = 41;
const int columnScheduleLastRow = 64;

/// One group's row from his schedule.
class ColumnLapCell {
  const ColumnLapCell({
    required this.code,
    required this.row,
    required this.bars,
    required this.lapMm,
  });

  final String code;
  final int row;

  /// The bar count in column E, or 0 when the cell does not open with a count.
  final int bars;

  /// Column J: the lap at each casting joint, mm.
  final double lapMm;
}

/// His column rows, keyed by the group code, or empty when no file is open or
/// the block is not where it was.
Future<Map<String, ColumnLapCell>> columnLapsFromFile() async {
  if (WorkbookService.filePath == null) return const {};
  final wb = await WorkbookService.load(only: {columnScheduleSheetName});
  final cells = wb.sheet(columnScheduleSheetName);

  String text(String ref) {
    final v = cells[ref]?.cached;
    if (v == null) return '';
    if (v.k == VK.str) return (v.s ?? '').trim();
    if (v.k == VK.num) return (v.n ?? 0).toString();
    return '';
  }

  final out = <String, ColumnLapCell>{};
  for (var row = columnScheduleFirstRow; row <= columnScheduleLastRow; row++) {
    final code = text('A$row');
    if (code.isEmpty) continue;
    final lap = double.tryParse(text('J$row').replaceAll(' ', ''));
    if (lap == null) continue;
    final bars = int.tryParse(
      RegExp(r'^\s*(\d+)').firstMatch(text('E$row'))?.group(1) ?? '',
    );
    out[code] = ColumnLapCell(
      code: code,
      row: row,
      bars: bars ?? 0,
      lapMm: lap,
    );
  }
  return out;
}
