// Runs the torsion checks without Flutter, so the engine can be verified on a
// machine that has only the Dart SDK:
//   dart run tool/torsion_check.dart
// Exit code 0 means every check passed.
import '../test/torsion_cases.dart';

void main() {
  var failed = 0;
  for (final c in torsionCases()) {
    final problem = c.run();
    if (problem == null) {
      print('PASS  ${c.name}');
    } else {
      failed++;
      print('FAIL  ${c.name}\n      $problem');
    }
  }
  print('${torsionCases().length - failed} passed, $failed failed');
  if (failed > 0) throw StateError('$failed torsion checks failed');
}
