// One verdict for a beam line, from the checks the design already made.
//
// The beams screen printed no verdict at all: a line that could not be designed
// looked like a line that was. This is a layer over the design, not a change to
// it - the engine that computes the section stays as it is, and this reads what
// it computed and says where the line stands.
//
// The order is: a check that broke, then an input that was never entered, then
// a question, then a pass. A broken check outranks a missing input because the
// design still computes shear and flexure without the fire period, so both can
// be true at once and the broken one is what a person has to act on.

import 'beam_loads.dart';
import 'design/element_status.dart';
import 'cover_inputs.dart';

enum BeamVerdict {
  /// A required input is missing, so the checks below it never ran.
  inputBlocked('INPUT BLOCKED', 'مدخلات ناقصة'),

  /// A check from the code broke.
  fail('FAIL', 'راسب'),

  /// The check could not be applied with confidence, or the design had to be
  /// changed to make it hold. A person has to look before this is approved.
  review('REVIEW', 'مراجعة'),

  /// Every check that ran passed.
  pass('PASS', 'مقبول');

  const BeamVerdict(this.en, this.ar);
  final String en, ar;

  /// Which verdict wins when a sheet holds several. A check that broke outranks
  /// an input that was never entered, because the design still computes shear
  /// and flexure without the fire period: both can be true, and the broken one
  /// is what a person has to act on.
  int get priority => switch (this) {
    BeamVerdict.fail => 0,
    BeamVerdict.inputBlocked => 1,
    BeamVerdict.review => 2,
    BeamVerdict.pass => 3,
  };
}

/// Why a line stands where it stands, in the words of the check that decided it.
class BeamVerdictResult {
  const BeamVerdictResult(this.verdict, this.reason);
  final BeamVerdict verdict;
  final String reason;
}

BeamVerdictResult beamVerdictOf(BeamLineDesign line) {
  final d = line.design;
  final covers = line.inputs.covers;

  // A check that broke comes first. A missing input means the checks below it
  // did not run, but it does not mean nothing ran: shear and flexure are
  // computed without a fire period, so a broken check and a missing input can
  // both be true, and the broken one is the thing a person must act on.
  if (d.qUmaxMPa > 0 && d.qMPa > d.qUmaxMPa) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'q ${d.qMPa.toStringAsFixed(2)} MPa over q_umax '
      '${d.qUmaxMPa.toStringAsFixed(2)} MPa (Eq 4-27): the section is too small '
      'in shear',
    );
  }

  // overran is not a field on the design; it is only visible as the governing
  // sentence it writes. It is read here rather than recomputed, so the two can
  // never disagree.
  if (d.governing.startsWith('no section fits the')) {
    return BeamVerdictResult(BeamVerdict.fail, 'no section fits the headroom');
  }

  // A code table limit: table 2-26 asks a beam to be 180 mm wide when it is
  // continuous and 250 mm when it is simply supported.
  if (!covers.beamWidthOk) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'the width is ${covers.beamWidthMm.toStringAsFixed(0)} mm against the '
      '${covers.beamMinimumWidthMm.toStringAsFixed(0)} mm table 2-26 asks for '
      '${covers.beamContinuous ? 'continuous' : 'simply supported'}',
    );
  }

  // The fire period is an input. With none set the cover was never checked, and
  // calling that a pass would show a line as clean that was never checked for
  // fire at all.
  if (line.inputs.firePeriodHours == null) {
    return const BeamVerdictResult(
      BeamVerdict.inputBlocked,
      'no fire period is set on the project, so the cover was never checked '
      'against table 2-26: set it at the top of the Model sheet, cover and fire',
    );
  }

  if (line.inputs.firePeriodHours != CoverInputs.firePeriodHours) {
    return BeamVerdictResult(
      BeamVerdict.review,
      '${line.inputs.firePeriodHours!.toStringAsFixed(0)} h fire period: only '
      'the two-hour row is transcribed, so no cover was checked against it',
    );
  }

  // 75 mm is engineering judgement, not a code value (see beam_design.dart's
  // own note on the floor). A person has to look at it; it is not a clause the
  // line broke.
  if (!d.shearOk) {
    return BeamVerdictResult(
      BeamVerdict.review,
      'stirrups at ${d.stirrupSpacingMm.toStringAsFixed(0)} mm centres, below '
      'the 75 mm the app treats as too tight to build',
    );
  }

  // Torsion: a beam designed for torsion and refused is not a beam that
  // passed. The design carries its own verdict, its reason and its two flags,
  // and the beam's verdict read none of them - so a line whose torsion was
  // refused came back PASS. Refused is FAIL; left out under the clause's own
  // limit is PARTIAL, because nothing was designed and nothing was checked.
  final torsion = d.torsion;
  if (torsion != null) {
    if (torsion.refused) {
      return BeamVerdictResult(
        BeamVerdict.fail,
        'torsion refused: ${torsion.reason}',
      );
    }
    if (torsion.ignored) {
      return BeamVerdictResult(
        BeamVerdict.review,
        'torsion left out below the limit the clause sets, so no torsion steel '
        'was designed: ${torsion.reason}',
      );
    }
    if (torsion.verdict.startsWith('FAIL')) {
      return BeamVerdictResult(
        BeamVerdict.fail,
        'torsion: ${torsion.reason}',
      );
    }
  }

  // A moment over the section's limit with no compression steel is a section
  // that does not carry its moment at all. The doubly reinforced case is not
  // this: it has compression steel, the clause allows it (٤-٢-١-٢-٤-د, p.4-8),
  // and it is turned into REVIEW below. Failing it here would fail a design the
  // clause permits.
  if (!d.flexureOk && !d.reliesOnCompressionSteel) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'the moment ${d.muKNm.toStringAsFixed(1)} kN.m is over the section limit '
      '${d.muLimKNm.toStringAsFixed(1)} kN.m (Eq 4-1, p.4-4) and the section '
      'carries no compression steel',
    );
  }

  // cl ٤-٢-١-٢-٤-د, printed p.4-8: a section that leans on compression steel
  // is not a plain pass. It is a beam with top steel sized for a moment, which
  // is harder to build and harder to inspect, and the clause's own item 4
  // prefers a larger section. A verdict that said «passes» without saying this
  // is the same defect as a green row with no numbers.
  if (d.reliesOnCompressionSteel) {
    return BeamVerdictResult(
      BeamVerdict.review,
      d.compressionSteelLine.isEmpty
          ? 'this section leans on compression steel (cl ٤-٢-١-٢-٤-د, p.4-8)'
          : d.compressionSteelLine,
    );
  }

  return const BeamVerdictResult(
    BeamVerdict.pass,
    'every check that ran passed',
  );
}

/// The line's state on screen, with the deflection counted.
///
/// A beam whose every check ran and passed still has not been checked for
/// deflection: `beamDeflection` exists and nothing calls it yet, because three
/// of its inputs - the sustained share of the live load, the two duration
/// factors and the support factor - are not values this project holds. Until
/// they are, PASS is PARTIAL: a badge that reads WORKING on a member whose
/// deflection was never computed is a claim the app has not earned, and an
/// absent check looks exactly like a passing one.
ElementStatus beamElementStatus(
  BeamVerdict verdict, {
  required bool deflectionComputed,
}) => switch (verdict) {
  BeamVerdict.pass =>
    deflectionComputed ? ElementStatus.working : ElementStatus.partial,
  BeamVerdict.review => ElementStatus.review,
  BeamVerdict.fail => ElementStatus.fail,
  BeamVerdict.inputBlocked => ElementStatus.invalid,
};
