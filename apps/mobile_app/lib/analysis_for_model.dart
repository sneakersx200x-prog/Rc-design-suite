// The frame analysis the app already runs, exposed for a screen.
//
// Every column's joint moment comes from one plane frame per grid line, solved
// storey by storey. Until now that only happened inside the column engine, so
// no screen could show the analysis itself. This is the same solve, called
// once, so the Analysis screen prints the frame the columns were designed on
// rather than a second opinion.

import 'building_model.dart';
import 'column_engine.dart';
import 'line_frame.dart';
import 'app_state.dart';

/// One grid line's frame, as the columns were designed from it.
class AnalysisLine {
  const AnalysisLine(this.name, this.frame);

  final String name;
  final LineFrameResult frame;
}

/// Every beam line's frame for this model, in the model's own order, and the
/// reason there is none when a load the frame needs is not entered.
///
/// A line that cannot be loaded is left out rather than solved on a zero, and
/// [refusal] carries the sentence the screen prints: a table of frames built on
/// a missing dead load is a table for another building.
({List<AnalysisLine> lines, String? refusal}) analysisForModel(
  BuildingModel model,
) {
  // The project's grades: the frame's stiffness and the column design under it
  // come off them, and a config without them refuses - which reads on the
  // analysis page as a table of frames built on nothing.
  final config = columnsConfigFromAppState();
  final cache = <String, LineFrameResult>{};
  final lines = <AnalysisLine>[];
  for (final l in model.beamLines) {
    final f = solveLineFrameEnveloped(
      model,
      l,
      floorsPerGroup: config.floorsPerGroup,
      cache: cache,
    );
    if (f != null) lines.add(AnalysisLine(l.name, f));
  }
  return (
    lines: lines,
    refusal: lines.isEmpty
        ? model.designLoadMissing ?? 'the frame has no loads to carry'
        : null,
  );
}

/// Equilibrium, line by line: the load put on the frame against the reactions
/// it gives back. A frame that does not balance is a solver defect, and it is
/// printed rather than assumed away.
class AnalysisBalance {
  const AnalysisBalance(this.line, this.loadKN, this.reactionKN);

  final String line;
  final double loadKN;
  final double reactionKN;

  double get differenceKN => reactionKN - loadKN;

  bool get balances => differenceKN.abs() <= 1e-6 * (loadKN.abs() + 1);
}
