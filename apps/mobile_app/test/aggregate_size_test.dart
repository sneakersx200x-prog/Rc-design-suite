// The maximum aggregate size the minimum clear bar spacing check (7-3-3-1)
// will read. Nothing computes with it yet; this holds the input itself: a
// default of 20 mm, the four sizes the app offers, and a value that survives
// the copy path.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/cover_inputs.dart';

void main() {
  test('the aggregate size defaults to 20 mm and travels with the covers', () {
    const c = CoverInputs();
    expect(c.aggregateSizeMm, 20);
    final bigger = c.withGeometry(aggregateSizeMm: 25);
    expect(bigger.aggregateSizeMm, 25);
    expect(bigger.slabMm, c.slabMm, reason: 'the covers must not move with it');
    expect(
      bigger.aggregate,
      c.aggregate,
      reason: 'the aggregate type is separate',
    );
  });
}
