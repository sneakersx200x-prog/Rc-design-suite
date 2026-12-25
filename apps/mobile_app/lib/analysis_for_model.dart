// The frame analysis the app already runs, exposed for a screen.
//
// Every column's joint moment comes from one plane frame per grid line, solved
// storey by storey. Until now that only happened inside the column engine, so
// no screen could show the analysis itself. This is the same solve, called
// once, so the Analysis screen prints the frame the columns were designed on
// rather than a second opinion.

import 'dart:math' as math;

import 'building_model.dart';
import 'frame3_for_model.dart';
import 'frame3d.dart';
import 'line_frame.dart';
import 'app_state.dart';

/// One grid line's frame, as the columns were designed from it.
class AnalysisLine {
  const AnalysisLine(
    this.name,
    this.frame, {
    this.spaceTopKNm,
    this.spaceBaseKNm,
  });

  final String name;
  final LineFrameResult frame;

  /// The same joint's column moment in the 3D frame, worst over the storeys,
  /// beside the 2D one. Two numbers for one joint, printed side by side and
  /// labelled: a replacement that moved a screen's numbers with nothing beside
  /// it would make him the test rig. Null when the space frame could not be
  /// built, and the screen then prints nothing rather than a zero.
  final double? spaceTopKNm;
  final double? spaceBaseKNm;

  /// The 3D moment against the 2D one, or null when there is no 3D number.
  double? get differenceKNm {
    final top = spaceTopKNm;
    if (top == null) return null;
    // The envelope over storeys, not the bottom storey's row: the 3D number is
    // a maximum over every level, so the 2D one has to be too or the two are
    // not the same question.
    return top.abs() - frame.columnTopMomentEnvelopeKNm;
  }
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

  // The space frame, solved once, so every line can show the same joint in it
  // beside its own plane frame.
  ModelFrame3? space;
  Frame3Result? spaceResult;
  try {
    final fcu = config.fcu;
    if (fcu == null) throw StateError('no concrete grade for the space frame');
    space = frame3ForModel(model, fcuMpa: fcu);
    spaceResult = space.frame.solve();
  } catch (_) {
    // A space frame that cannot be built is not a reason to lose the plane
    // frames: the screen prints what it has and the 3D line is absent.
    space = null;
    spaceResult = null;
  }

  for (final l in model.beamLines) {
    final f = solveLineFrameEnveloped(
      model,
      l,
      floorsPerGroup: config.floorsPerGroup,
      cache: cache,
    );
    if (f == null) continue;
    final alongX = l.axis.toLowerCase().contains('x');
    final lineIndex = (int.tryParse(l.name.substring(1)) ?? 1) - 1;
    double? top, base;
    if (space != null && spaceResult != null) {
      for (var s = 0; s < f.columnTopMomentsKNm.length; s++) {
        final i = alongX ? s : lineIndex;
        final j = alongX ? lineIndex : s;
        final k = model.columns.indexWhere((c) => c.i == i && c.j == j);
        if (k < 0) continue;
        for (var lvl = 0; lvl < space.memberOfColumn.length; lvl++) {
          final m = spaceResult.memberForces[space.memberOfColumn[lvl][k]];
          // A column's local z is global +Z and its local y is global -X, so a
          // moment in the X-Y plane (an X line's) is momentZ and one in the
          // Z-Y plane (a Y line's) is -momentY.
          final t = alongX ? m.momentZJ : -m.momentYJ;
          final b = alongX ? m.momentZI : -m.momentYI;
          if (top == null || t.abs() > top.abs()) top = t;
          if (base == null || b.abs() > base.abs()) base = b;
        }
      }
    }
    lines.add(
      AnalysisLine(
        l.name,
        f,
        spaceTopKNm: top == null
            ? null
            : math.max(top.abs(), 0) * (top < 0 ? -1 : 1),
        spaceBaseKNm: base == null
            ? null
            : math.max(base.abs(), 0) * (base < 0 ? -1 : 1),
      ),
    );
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
