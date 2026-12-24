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
import 'app_state.dart';
import 'pile_cap_engine.dart';

class PileCapProject {
  PileCapProject({PileCapInput? input})
    // No grades until the project gives them: a cap opens on its geometry and
    // its loads, and the two grades are the project's.
    : input = input ?? const PileCapInput(),
      // Built with a cap in hand is a cap somebody chose; the starter is not.
      edited = input != null;

  /// The cap the app is working on. One instance, so the screen, the schedule
  /// and the report all design the same cap - a second copy would let them
  /// disagree without either of them saying so.
  static PileCapProject shared = PileCapProject();

  /// Back to the starter cap. Tests use it so one test's edit is not the next
  /// test's opening state.
  static void resetShared() => shared = PileCapProject();

  PileCapInput input;

  /// True once the cap has been written to - by the screen's own edit or by a
  /// caller that built this project on a cap of its own.
  ///
  /// The set used to ask whether the input was the untouched starter by
  /// comparing it to `const PileCapInput()` with `identical()`. A const literal
  /// is canonicalised, so that test held right up until the cap was built some
  /// other way - a copy of the starter numbers made at run time, or, the moment
  /// it happens, a project grade put on it. Then «he never set this» turned
  /// false and nothing failed: the set would draw a cap an engineer never
  /// entered, silently, on a shop drawing. A flag written by the one path that
  /// changes the cap cannot be wrong in that direction.
  bool edited;

  /// The cap's design, or null when the project has not given the grades.
  /// The input the engine designs from: the cap's own numbers plus the one
  /// number that is not the cap's - the nominal maximum aggregate size, which
  /// belongs to the project's cover inputs. It used to be the engine's own
  /// default of 20 mm, so the clear-spacing floor was computed from a value no
  /// one had entered.
  PileCapInput get designInput =>
      input.copyWith(maxAggregateMm: coverInputsFromAppState().aggregateSizeMm);

  PileCapResult? design() => designPileCap(designInput);

  void update(PileCapInput next) {
    input = next;
    edited = true;
  }
}
