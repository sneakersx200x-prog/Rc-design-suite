import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_sections.dart';

// The band arithmetic, pinned on its own.
//
// The key is a contract between two frames that both have to find the same
// section for the same column at the same storey. A contract with two
// definitions is not a contract, so the cut lives in one function and this
// test pins the cut rather than the read: if the band arithmetic changes, it
// fails here before it fails inside two solvers.
void main() {
  test('six storeys cut into bands of one, two and three', () {
    // floorsPerGroup 1: every storey is its own band.
    expect(
      [for (var l = 0; l < 6; l++) columnBandFor(l, 1)],
      [1, 2, 3, 4, 5, 6],
    );
    // 2: two storeys a band.
    expect(
      [for (var l = 0; l < 6; l++) columnBandFor(l, 2)],
      [1, 1, 2, 2, 3, 3],
    );
    // 3: three a band.
    expect(
      [for (var l = 0; l < 6; l++) columnBandFor(l, 3)],
      [1, 1, 1, 2, 2, 2],
    );
  });

  test('a band of zero floors is refused, not read as one', () {
    // It used to fall back to one storey a band. That is a zero meaning two
    // things: an uninitialised value, and "no grouping". They are not the same
    // building, and a caller that meant one of them would get the other.
    expect(() => columnBandFor(0, 0), throwsArgumentError);
    expect(() => columnSectionKey('C1', 3, -2), throwsArgumentError);
  });

  test('the key is the column and its band, and nothing else', () {
    expect(columnSectionKey('C3', 0, 2), 'C3-G1');
    expect(columnSectionKey('C3', 1, 2), 'C3-G1');
    expect(columnSectionKey('C3', 2, 2), 'C3-G2');
    expect(columnSectionKey('C12', 4, 1), 'C12-G5');
  });
}
