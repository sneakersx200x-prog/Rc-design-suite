// The maximum aggregate size the minimum clear bar spacing check (7-3-3-1)
// will read. Nothing computes with it yet; this holds the input itself: a
// default of 20 mm, the four sizes the app offers, and a value that survives
// the copy path.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/cover_inputs.dart';

void main() {
  test('the aggregate size has no default and travels with the covers', () {
    const c = CoverInputs();
    // Null, not 20: the clear-spacing floor is built on this number, and a
    // floor computed from a value the project never entered is an answer to a
    // question nobody asked.
    expect(c.aggregateSizeMm, isNull);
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
