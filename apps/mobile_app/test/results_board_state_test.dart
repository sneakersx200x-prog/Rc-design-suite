import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/results_board.dart';

/// A row's word must agree with its own numbers.
///
/// The screen answers "is this over the limit" at a glance, so a row that says
/// "OK" with a value above its ceiling is worse than a blank: it is a wrong
/// answer delivered confidently. This reads each row the way a person does and
/// holds the row's word to it.
double? _number(String? s) {
  if (s == null) return null;
  final m = RegExp(r'-?\d+(\.\d+)?').firstMatch(s);
  return m == null ? null : double.parse(m.group(0)!);
}

void main() {
  test('every computed row agrees with its own limit', () {
    const rows = <BoardCheck>[
      BoardCheck(label: 'a', value: '5', maxLimit: '6', utilisation: 0.83),
      BoardCheck(label: 'b', value: '140 mm', minLimit: '134.7', utilisation: 0.96),
      BoardCheck(label: 'c', value: '700 mm', maxLimit: '900', utilisation: 0.78),
      BoardCheck(label: 'd', value: '0.411', maxLimit: '0.50', utilisation: 0.82),
      BoardCheck(label: 'e', value: '417 kg/m3', maxLimit: '450', utilisation: 0.93),
    ];
    for (final r in rows) {
      final v = _number(r.value)!;
      final limit = _number(r.maxLimit) ?? _number(r.minLimit);
      expect(limit, isNotNull, reason: '${r.label} has a value and no limit');
      final inside = r.maxLimit != null ? v <= limit! : v >= limit!;
      expect(
        r.resolved == BoardState.ok,
        inside,
        reason: '${r.label}: $v against $limit says '
            '${inside ? 'inside' : 'over'}, the row says ${r.resolved}',
      );
    }
  });

  test('a row over its limit is a review, and an uncomputed row is neither', () {
    const over = BoardCheck(label: 'x', value: '520', maxLimit: '450', utilisation: 1.15);
    expect(over.resolved, BoardState.review);
    const blank = BoardCheck(label: 'y', note: 'Cases to review');
    expect(blank.resolved, BoardState.notComputed);
    const incomplete = BoardCheck(label: 'z', value: '0 fails', state: BoardState.review);
    expect(incomplete.resolved, BoardState.review,
        reason: 'zero failures from a check that has not run is not a pass');
  });
}
