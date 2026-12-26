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
import 'bar_schedules.dart';
import 'combined_footing_engine.dart';

class CombinedFootingProject {
  CombinedFootingProject({CombinedFootingInput? input})
    : input = input ?? const CombinedFootingInput(),
      // Built with a footing in hand is a footing somebody chose.
      edited = input != null;

  /// One instance, so the screen, the schedule and the report cannot disagree.
  static CombinedFootingProject shared = CombinedFootingProject();

  /// Back to the starter footing. Tests use it so one test's edit is not the
  /// next test's opening state.
  static void resetShared() => shared = CombinedFootingProject();

  CombinedFootingInput input;

  /// True once the footing has been written to. The same flag the cap carries,
  /// for the same reason: `identical(input, const CombinedFootingInput())` was
  /// a reference test standing in for «has he set this», and it answers yes for
  /// any equal footing built at run time.
  bool edited;

  /// The design, or null when the project has not given the soil report's
  /// pressure or the two grades.
  CombinedFootingDesign? design() {
    // The aggregate is the project's, not the footing's: one nominal size
    // governs every clear spacing in the building, and a footing carrying its
    // own copy is a footing that can disagree with the cap beside it.
    final agg = input.maxAggregateMm ?? projectAggregateMm();
    final withAgg = agg == null || agg == input.maxAggregateMm
        ? input
        : input.copyWith(maxAggregateMm: agg);
    return CombinedFootingDesign.tryFrom(withAgg);
  }

  void update(CombinedFootingInput next) {
    input = next;
    edited = true;
  }
}
