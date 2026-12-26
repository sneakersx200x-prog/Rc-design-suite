import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/design/results_board.dart';
import 'package:astruct/results_board_feed.dart';

AggregateCheck _check({
  required CheckState state,
  double? limitMm = 20,
  bool missingInput = false,
}) => AggregateCheck(
  id: 'agg-1',
  title: 'nominal maximum aggregate size',
  actualMm: 20,
  limitMm: limitMm,
  clause: '4-2-1-1',
  page: '24',
  state: state,
  reason: 'the cover is not entered, so the limit is not computed',
  missingInput: missingInput,
);

void main() {
  test('a passed check keeps the engine verdict and draws its ceiling', () {
    final row = boardRowFromAggregate(_check(state: CheckState.pass));
    expect(row.state, BoardState.ok);
    expect(row.rule, BoardRule.ceiling);
    // The bar is the provided size over the limit it must stay under.
    expect(row.utilisation, closeTo(1.0, 1e-9));
    expect(row.maxLimit, '20.0 mm');
    expect(row.reason, isNull);
  });

  test('a review with an input missing is not computed, and says which input', () {
    final row = boardRowFromAggregate(
      _check(state: CheckState.review, limitMm: null, missingInput: true),
    );
    // REVIEW would say the print was read and the answer is doubtful. There is
    // no answer: nothing was computed.
    expect(row.state, BoardState.notComputed);
    expect(row.utilisation, isNull);
    expect(row.maxLimit, isNull);
    expect(row.reason, contains('cover'));
  });

  test('a review with the input present stays a review, with its reason', () {
    final row = boardRowFromAggregate(
      _check(state: CheckState.review, missingInput: false),
    );
    expect(row.state, BoardState.review);
    expect(row.reason, isNotNull);
  });

  test('the family is one row per check the engine produced', () {
    final rows = boardRowsFromAggregate([
      _check(state: CheckState.pass),
      _check(state: CheckState.fail),
    ]);
    expect(rows.length, 2);
    expect(rows.map((r) => r.state), [BoardState.ok, BoardState.fail]);
  });
}
