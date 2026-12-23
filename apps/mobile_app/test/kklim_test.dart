import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/k_limits.dart';
import 'package:astruct/slab_engine.dart';

void main() {
  test("kKlim follows the sheet's grade tables, not one frozen number", () {
    expect(kKlimFor(400), closeTo(0.223232, 1e-6));
    expect(kKlimFor(420), closeTo(0.217248, 1e-6));
    expect(kKlimFor(600), closeTo(0.192672, 1e-6));
    expect(kKlimFor(700), closeTo(0.18, 1e-6));
    expect(kKlimFor(400, redistribution: false), closeTo(0.279552, 1e-6));
  });
}
