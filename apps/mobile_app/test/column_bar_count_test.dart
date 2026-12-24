import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/slab_drawings.dart';

// A reader counts the bars in a column section and believes the count, so the
// drawn count must equal the designed count for every value, odd or even.
void main() {
  const tie = Rect.fromLTRB(10, 10, 110, 210);

  test('the drawn count is the designed count, 4 through 12', () {
    for (var bars = 4; bars <= 12; bars++) {
      expect(
        columnBarOffsets(tie, bars).length,
        bars,
        reason: 'a column of $bars bars must draw $bars',
      );
    }
  });

  test('the four corners always carry a bar', () {
    for (var bars = 4; bars <= 12; bars++) {
      final p = columnBarOffsets(tie, bars);
      for (final corner in [
        const Offset(10, 10),
        const Offset(110, 10),
        const Offset(10, 210),
        const Offset(110, 210),
      ]) {
        expect(p, contains(corner), reason: 'corner $corner with $bars bars');
      }
    }
  });

  test('the odd bar goes on a face and not on a corner twice', () {
    // 5 bars is four corners and one in the middle of the top face.
    final p = columnBarOffsets(tie, 5);
    expect(p.where((o) => o.dy == 10).length, 3);
    expect(p.where((o) => o.dy == 210).length, 2);
  });
}
