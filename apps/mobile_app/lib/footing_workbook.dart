// The footing engine's inputs, read from the workbook the app has open.
//
// The screen used to design from a constant, so its own side of the comparison
// was an older file's footings on every project. These inputs come from the
// same rows the file panel prints: the active rows of the Footings sheet, C for
// the name, D for the position, E for the axial, F and G for the column, H and I
// for the two moments. A cell that is not there is named rather than filled in.

import 'eval/graph.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'footing_engine.dart';

/// The sheet, exactly as his workbook names it.
const String footingsSheet = 'القواعد Footings';

class FootingsFromFile {
  const FootingsFromFile({required this.inputs, required this.missing});

  /// One per active row, in sheet order.
  final List<FootingInput> inputs;

  /// Cells a row needed and does not have, as references like 'H19'. A row with
  /// a missing cell contributes no input: half a footing is not a footing.
  final List<String> missing;
}

/// The footings the open workbook describes, or null when no workbook is open.
Future<FootingsFromFile?> footingsFromWorkbook() async {
  final Workbook wb;
  try {
    wb = await WorkbookService.load(only: {footingsSheet});
  } on WorkbookMissing {
    return null;
  }
  final cells = wb.sheet(footingsSheet);
  final rows = <int>[];
  for (final e in cells.entries) {
    final m = RegExp(r'^C(\d+)$').firstMatch(e.key);
    if (m == null) continue;
    if (!RegExp(r'^F\d+$').hasMatch(e.value.cached.s ?? '')) continue;
    final active = cells['B${m.group(1)}']?.cached;
    if (active == null || active.k != VK.num || active.n != 1) continue;
    rows.add(int.parse(m.group(1)!));
  }
  rows.sort();

  final inputs = <FootingInput>[];
  final missing = <String>[];
  for (final row in rows) {
    final name = cells['C$row']!.cached.s!;
    double? num(String col) {
      final v = cells['$col$row']?.cached;
      return v != null && v.k == VK.num ? v.n : null;
    }

    final type = num('D');
    final axial = num('E');
    final b = num('F');
    final h = num('G');
    final mx = num('H');
    final my = num('I');
    final absent = [
      if (type == null) 'D$row',
      if (axial == null) 'E$row',
      if (b == null) 'F$row',
      if (h == null) 'G$row',
      if (mx == null) 'H$row',
      if (my == null) 'I$row',
    ];
    if (absent.isNotEmpty) {
      missing.addAll(absent);
      continue;
    }
    inputs.add(
      FootingInput(
        code: name,
        type: FootingType.of(type!.round()),
        puKN: axial!,
        columnBMm: b!,
        columnHMm: h!,
        mxKNm: mx!,
        myKNm: my!,
      ),
    );
  }
  return FootingsFromFile(inputs: inputs, missing: missing);
}
