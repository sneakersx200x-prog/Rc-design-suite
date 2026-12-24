import 'beam_loads.dart';
import 'building_model.dart';
import 'project_store.dart';
import 'torsion_engine.dart';

/// Where a line's torsion comes from, and how it is stored.
///
/// The engine could always design torsion; nothing ever fed it. A beam line
/// built from the model carries no torque, so `torsionKNm` stayed 0, the
/// torsion design was never called on the beam path, and every beam came out
/// looking sound because a number nobody entered reads as a number of zero.
///
/// The input lives in the project's modules, one entry per line name, so it is
/// saved with the beam and survives a reload - and so the day an eccentric load
/// enters the model, a computed value can write the same entry and the manual
/// one still wins.
const String kTorsionModule = 'torsion';

/// Who put the number there. `manual` is typed by the engineer; `computed` is
/// the day the model knows the eccentricity. The screen prints it beside the
/// value, because a torque from a load is a different claim from a torque from
/// a person's analysis.
enum TorsionInputSource { manual, computed }

class BeamTorsionInput {
  const BeamTorsionInput({
    required this.tKNm,
    this.type,
    this.source = TorsionInputSource.manual,
  });

  final double tKNm;

  /// The type has no default: compatibility and equilibrium give different
  /// steel for the same torque, and choosing one silently would be inventing
  /// the engineer's decision.
  final TorsionType? type;
  final TorsionInputSource source;

  /// A torque with no type is a question, not a design.
  bool get needsType => tKNm > 0 && type == null;

  Map<String, dynamic> toJson() => {
    't': tKNm,
    if (type != null) 'type': type!.name,
    'source': source.name,
  };

  static BeamTorsionInput? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = j['t'];
    if (t is! num) return null;
    TorsionType? type;
    for (final v in TorsionType.values) {
      if (v.name == j['type']) type = v;
    }
    var source = TorsionInputSource.manual;
    for (final v in TorsionInputSource.values) {
      if (v.name == j['source']) source = v;
    }
    return BeamTorsionInput(tKNm: t.toDouble(), type: type, source: source);
  }
}

/// The line's stored torsion, or null when the line has none.
///
/// Null and zero are different answers: null is "nobody entered a torque", zero
/// is "the torque is zero". Only the second one is a design for no torsion, and
/// the screen says which it is holding.
BeamTorsionInput? readBeamTorsion(Project? p, String lineName) =>
    BeamTorsionInput.fromJson(p?.modules[kTorsionModule]?[lineName]);

void writeBeamTorsion(Project p, String lineName, BeamTorsionInput v) {
  final m = p.modules.putIfAbsent(kTorsionModule, () => <String, dynamic>{});
  m[lineName] = v.toJson();
}

/// What the screen says about the torsion input.
///
/// Three states, and none of them is a bare zero: an absent input, a torque
/// whose type is not named, and a torque that is ready to design. The middle
/// one is a REVIEW line, because the engine refuses to pick a type and a screen
/// that prints a number instead would be answering a question nobody asked.
String torsionInputLine(BeamTorsionInput? v) {
  if (v == null) {
    return 'no torsion entered for this line: the design runs on the shear '
        'alone. This is an empty input, not a design for T = 0, and the two are '
        'printed differently on purpose.';
  }
  final t = v.tKNm.toStringAsFixed(2);
  final from = v.source == TorsionInputSource.manual
      ? 'typed here'
      : 'computed from the model';
  if (v.needsType) {
    return 'REVIEW | torsion type not named: T = $t kN.m ($from). Compatibility '
        'reduces the torque to the cracking value and equilibrium carries it '
        'whole, so the type decides the steel. Nothing is designed until it is '
        'named.';
  }
  final type = v.type == TorsionType.compatibility
      ? 'compatibility: the torque is reduced to the cracking value'
      : 'equilibrium: the whole torque is carried';
  return 'T = $t kN.m ($from), $type.';
}

/// The torsion design for a line, from the inputs the line was designed with.
///
/// One function for every surface that needs it - the beam screen, its PDF, and
/// the schedule - so the torque a beam is designed for cannot be a torque the
/// schedule has not heard of.
TorsionDesign? torsionForLine({
  required BeamLineDesign lineDesign,
  required BeamLine line,
  BeamTorsionInput? input,
}) {
  if (input == null) return null;
  if (input.tKNm <= 0 && input.type == null) return null;
  final d = lineDesign.design;
  return designTorsion(
    TorsionInputs(
      widthMm: d.widthMm,
      depthMm: d.depthMm,
      effectiveDepthMm: d.dBottomMm,
      coverMm: lineDesign.inputs.coverMm,
      stirrupMm: d.stirrupBarMm,
      fcu: lineDesign.inputs.fcu,
      fy: lineDesign.inputs.fy,
      fys: 240,
      torsionKNm: input.tKNm,
      regionLengthM: line.beams.first.spanM,
      shearStressMpa: d.qMPa,
      shearConcreteMpa: d.qcuMPa,
      type: input.type,
      stirrupBarMm: d.stirrupBarMm,
      longBarMm: 16,
    ),
  );
}
