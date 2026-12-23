// The cap the app designs, held by the app.
//
// The engine takes one cap's inputs and returns every check on it. What the app
// has to hold is that input: the plan size, the depth, the column and where it
// sits, the load, the pile, and the two bar diameters. There is no file in this
// path and nothing to open - the cap starts as the numbers below and is
// recomputed every time one of them changes.
//
// The starter numbers are a nine-pile cap under a 600 column carrying 6000 kN,
// which is the cap the code's own worked case is drawn for. They are a starting
// point an engineer edits, not a design.
import 'pile_cap_engine.dart';

class PileCapProject {
  PileCapProject({PileCapInput? input}) : input = input ?? const PileCapInput();

  /// The cap the app is working on. One instance, so the screen, the schedule
  /// and the report all design the same cap - a second copy would let them
  /// disagree without either of them saying so.
  static PileCapProject shared = PileCapProject();

  /// Back to the starter cap. Tests use it so one test's edit is not the next
  /// test's opening state.
  static void resetShared() => shared = PileCapProject();

  PileCapInput input;

  PileCapResult design() => designPileCap(input);

  void update(PileCapInput next) => input = next;
}
