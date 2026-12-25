// The lateral cases a project can actually produce, and the ones it cannot.
//
// The space frame takes a LateralCase: a name, an axis and a force at every
// storey. The seismic module produces exactly that (SeismicValues.forces), and
// the wind module produces it per direction (windStoreyForcesKN). This file is
// the join, and it is pure: it takes the decoded input, not the screen, so a
// test can drive it without a widget.
//
// What it never does is invent a force. An input that is missing, or an engine
// that refused, comes back as a named gap - and a gap is what keeps the column
// design from being sized on gravity while the project says seismic.

import 'frame3_for_model.dart';
import 'seismic_engine.dart';

/// The seismic cases for a project, or the reason there are none.
///
/// Seismic acts along either axis, so a building gets two cases from one set of
/// storey forces: a column that is checked in one direction only is a column
/// whose weak axis nobody looked at.
({List<LateralCase> cases, String? missing}) seismicLateralCases(
  SeismicInput? input,
) {
  if (input == null) {
    return (
      cases: const [],
      missing:
          'the seismic page has no input saved for this project, so the '
          'seismic case has not been computed',
    );
  }
  final report = SeismicActions.run(input);
  if (report.refused) {
    final why = [
      for (final g in report.gates)
        if (g.message.isNotEmpty) g.message,
    ].join(' ');
    return (
      cases: const [],
      missing: why.isEmpty
          ? 'the seismic case was refused by the module'
          : 'the seismic case was refused: $why',
    );
  }
  final storeys = report.values?.forces ?? const <SeismicStoreyForce>[];
  final forces = [for (final s in storeys) s.forceKN];
  if (forces.isEmpty) {
    return (
      cases: const [],
      missing: 'the seismic module computed no storey forces',
    );
  }
  return (
    cases: [
      LateralCase(name: 'seismic, along X', axis: 'x', storeyForcesKN: forces),
      LateralCase(name: 'seismic, along Y', axis: 'y', storeyForcesKN: forces),
    ],
    missing: null,
  );
}
