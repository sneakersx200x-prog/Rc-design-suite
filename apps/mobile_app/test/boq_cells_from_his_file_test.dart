// The two steel figures on his bill, read out of his file by the app's own
// reader, and what the app's own bill is allowed to be compared to.
//
// Why this test exists: b499o changed the column steel and the total (the
// column laps went from one joint per line to four), and no golden moved. A
// golden that does not move is not evidence that a number was read - it is only
// evidence that something was drawn. So the two cells are read by name here and
// pinned.
//
// The file, sheet «الكميات BOQ», as stored in b499o:
//   row 26 «أعمدة – أسياخ رئيسية | Columns – bars»   D = 4102.31 net, E = 4430.50 after waste
//   row 27 «أعمدة – كانات | Columns – ties»          D = 1513.26 net, E = 1634.32 after waste
//   row 32 «إجمالي الحديد | Total steel»             D = 26985.59 net, E = 29144.44 after waste
//   row 33 «إجمالي الحديد (طن)»                      D = 29.144 t (after waste)
//
// What each number is, because two of them get confused for each other:
//   - 4,102 is the bars line only. Column steel is bars plus ties, 5,615.58 net.
//   - 29.144 t is the total AFTER waste. The net total is 26,985.59 kg.
//   - The app's bill carries no waste factor, so its total is a net total and
//     cannot be compared with 29.144. The pair to compare it with is
//     26,985.59; the pair to compare column steel with is 5,615.58.
//
// And the thing that matters more than either: the app's bill is COMPUTED by
// its own engine from the model in the project. It does not read these cells.
// A match between the two is a parity result - the engine and his sheet agree -
// and it is not evidence that the screen reads his file. That sentence is in
// doc/code-gaps.md as well, so nobody later reads a matching bill as a read.

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/xlsx_workbook.dart';

/// b499o, by content. The file on this machine was called b498 and held a
/// different building (D26 = 3018.97, not 4102.31), and the test failed for a
/// reason that had nothing to do with the app: a name is not evidence of what a
/// file holds, so the file is found by the hash of its bytes.
const _sha256 =
    '64ad58e1db22009a0d3ab2762519334c304f5358f7ffce895479bd00497e3dd8';

/// Every .xlsx under the downloads folder, hashed, looking for the one workbook
/// this test is about. Null when it is not on this machine.
String? _findWorkbook() {
  final dir = Directory('/downloads');
  if (!dir.existsSync()) return null;
  for (final f in dir.listSync()) {
    if (f is! File || !f.path.toLowerCase().endsWith('.xlsx')) continue;
    if (sha256.convert(f.readAsBytesSync()).toString() == _sha256)
      return f.path;
  }
  return null;
}

const _sheet = 'الكميات BOQ';

double? _number(Workbook wb, String cell) {
  final c = wb.sheet(_sheet)[cell];
  if (c == null) return null;
  return double.tryParse('${c.cached}'.replaceAll(',', ''));
}

void main() {
  // His file is not in the tree: it is his, and the build reads it from where he
  // keeps it. When it is not there this test says so and stops rather than
  // failing the tree for a file that is not ours to ship.
  final file = _findWorkbook();
  final absent = file == null
      ? 'his b499o workbook is not on this machine: no .xlsx under /downloads '
            'has sha256 $_sha256'
      : false;

  test('the column steel and the total on his bill, read by the app\'s reader', () async {
    final wb = await XlsxWorkbook.load(file!);

    final barsNet = _number(wb, 'D26');
    final tiesNet = _number(wb, 'D27');
    final totalNet = _number(wb, 'D32');
    final totalAfterWaste = _number(wb, 'E32');
    final totalTonnes = _number(wb, 'D33');

    expect(barsNet, isNotNull, reason: 'D26 is the column bars line');
    expect(barsNet!, closeTo(4102.31, 0.01));
    expect(tiesNet!, closeTo(1513.26, 0.01));

    // Column steel is the two lines together, and this is the figure the app's
    // bill line may be compared with.
    expect(barsNet + tiesNet, closeTo(5615.58, 0.01));

    // The net total, and the after-waste total kept beside it so the difference
    // between them is never mistaken for drift in the engine.
    expect(totalNet!, closeTo(26985.59, 0.01));
    expect(totalAfterWaste!, closeTo(29144.44, 0.01));
    expect(totalTonnes!, closeTo(29.144, 0.001));
    expect(totalAfterWaste - totalNet, closeTo(2158.85, 0.01));
  }, skip: absent);
}
