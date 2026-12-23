// The torsion checks, run by flutter test. The cases themselves live in
// test/torsion_cases.dart and are also runnable without Flutter by
// tool/torsion_check.dart, so the engine is verified even where no Flutter
// toolchain exists.
import 'package:flutter_test/flutter_test.dart';

import 'torsion_cases.dart';

void main() {
  for (final c in torsionCases()) {
    test(c.name, () {
      expect(c.run(), isNull);
    });
  }
}
