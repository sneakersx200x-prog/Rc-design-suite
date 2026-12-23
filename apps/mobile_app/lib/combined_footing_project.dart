// The combined footing the app designs, held by the app.
//
// One footing under two columns, and the strap beam when the resultant sits off
// the centroid far enough to need one. The engine takes the input and returns
// every number; what the app has to hold is the input, so the screen, the
// schedule and the report all design the same footing.
//
// The starter numbers are two 1500 kN columns five metres apart on 200 kN/m²
// soil - an ordinary pair, not a design. They are a starting point an engineer
// edits.
import 'combined_footing_engine.dart';

class CombinedFootingProject {
  CombinedFootingProject({CombinedFootingInput? input})
    : input = input ?? const CombinedFootingInput();

  /// One instance, so the screen, the schedule and the report cannot disagree.
  static CombinedFootingProject shared = CombinedFootingProject();

  /// Back to the starter footing. Tests use it so one test's edit is not the
  /// next test's opening state.
  static void resetShared() => shared = CombinedFootingProject();

  CombinedFootingInput input;

  CombinedFootingDesign design() => CombinedFootingDesign(input);

  void update(CombinedFootingInput next) => input = next;
}
