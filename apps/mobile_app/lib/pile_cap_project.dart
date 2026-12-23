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

  /// Where the numbers came from when they were imported from his file, as the
  /// row prints it. Null while the cap is the app's own.
  String? importedFrom;

  PileCapResult design() => designPileCap(input);

  void update(PileCapInput next) {
    input = next;
    // An edit after an import makes the numbers the engineer's, not his file's.
    importedFrom = null;
  }

  /// His file, read once on purpose. The screen owns the numbers from here.
  void importFrom(PileCapInput next, String label) {
    input = next;
    importedFrom = label;
  }
}
