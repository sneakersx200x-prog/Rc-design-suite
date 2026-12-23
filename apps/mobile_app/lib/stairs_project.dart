// The stair the project holds, in one place.
//
// Same shape as the cap and the combined footing: one input the engineer edits,
// designed by the engine, drawn and reported from that one object. It is not
// persisted into the project store yet, which is the same gap those two still
// have and is written down in doc/code-gaps.md.
import 'stair_engine.dart';

class StairsProject {
  StairsProject({StairInput? input}) : input = input ?? const StairInput();

  static StairsProject shared = StairsProject();

  static void resetShared() => shared = StairsProject();

  StairInput input;

  StairResult get design => StairEngine.run(input);

  void set(StairInput next) => input = next;
}
