// The beam screen's numbers, read from the workbook's own Beams row.
//
// Nothing here recomputes a formula in Dart by hand: the screen writes the
// person's inputs into the row's input cells and asks the evaluator for the
// cells the row's own formulas produce. The status cell is the sheet's own
// sentence, shown as it is.

import 'evaluator.dart';
import 'value.dart';

const String beamSheetName = 'الكمرات Beams';

/// The columns of one beam row, by their header labels on row 7.
class BeamRow {
  const BeamRow({
    required this.row,
    required this.width,
    required this.depth,
    required this.spanM,
    required this.muPos,
    required this.muNegLeft,
    required this.muNegRight,
    required this.quLeft,
    required this.quRight,
  });

  final int row;
  final double width, depth, spanM;
  final double muPos, muNegLeft, muNegRight, quLeft, quRight;
}

class BeamSheetResult {
  const BeamSheetResult(this.values);
  final Map<String, V> values;

  V operator [](String column) => values[column] ?? const V.empty();
  double? number(String column) {
    final v = this[column];
    if (v.k == VK.num) return v.n;
    return null;
  }

  String? get status => this['EG'].k == VK.str ? this['EG'].s : null;
  String get releaseStatus => this['EH'].k == VK.str ? this['EH'].s! : '';
}

class BeamSheet {
  BeamSheet(this.ev);
  final Evaluator ev;

  static const List<String> outputColumns = [
    'AN',
    'AO',
    'AS',
    'AT',
    'AZ',
    'BA',
    'BF',
    'BL',
    'BM',
    'BP',
    'BU',
    'BV',
    'CF',
    'EG',
  ];

  /// Write the inputs the screen owns, then read the row.
  BeamSheetResult design(BeamRow r) {
    final row = r.row;
    ev.setInput(beamSheetName, 'T$row', V.num(r.width));
    ev.setInput(beamSheetName, 'AA$row', V.num(r.depth));
    ev.setInput(beamSheetName, 'M$row', V.num(r.spanM));
    ev.setInput(beamSheetName, 'AH$row', V.num(r.muPos));
    ev.setInput(beamSheetName, 'AF$row', V.num(r.muNegLeft));
    ev.setInput(beamSheetName, 'AG$row', V.num(r.muNegRight));
    ev.setInput(beamSheetName, 'AI$row', V.num(r.quLeft));
    ev.setInput(beamSheetName, 'AJ$row', V.num(r.quRight));
    final out = <String, V>{};
    for (final c in outputColumns) {
      out[c] = ev.cell(beamSheetName, '$c$row');
    }
    return BeamSheetResult(out);
  }

  /// The row as the workbook holds it, with no inputs written.
  BeamRow rowFromWorkbook(int row) {
    double n(String c) {
      final v = ev.cell(beamSheetName, '$c$row');
      return v.k == VK.num ? v.n! : 0;
    }

    return BeamRow(
      row: row,
      width: n('T'),
      depth: n('AA'),
      spanM: n('M'),
      muPos: n('AH'),
      muNegLeft: n('AF'),
      muNegRight: n('AG'),
      quLeft: n('AI'),
      quRight: n('AJ'),
    );
  }
}
