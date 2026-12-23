// One verdict for a beam line, from the checks the design already made.
//
// The beams screen printed no verdict at all: a line that could not be designed
// looked like a line that was. This is a layer over the design, not a change to
// it - the engine that computes the section stays as it is, and this reads what
// it computed and says where the line stands.
//
// The order is the one the sheet uses in Beams!CH, and the one element_status
// already states for every other screen: an input that was never entered
// outranks everything below it, because nothing below it was computed; a check
// that broke outranks a question; a question outranks a pass.

import 'beam_loads.dart';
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

  // The fire period is an input. With none set the cover checks never ran, and
  // calling that a pass would show a line as clean that was never checked for
  // fire at all.
  if (line.inputs.firePeriodHours == null) {
    return const BeamVerdictResult(
      BeamVerdict.inputBlocked,
      'no fire period set, so the cover was never checked against the table',
    );
  }

  if (d.qUmaxMPa > 0 && d.qMPa > d.qUmaxMPa) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'q ${d.qMPa.toStringAsFixed(2)} MPa over q_umax '
      '${d.qUmaxMPa.toStringAsFixed(2)} MPa (Eq 4-27): the section is too small '
      'in shear',
    );
  }

  if (!d.shearOk) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'stirrups at ${d.stirrupSpacingMm.toStringAsFixed(0)} mm centres, '
      'closer than the 75 mm that can be built',
    );
  }

  // overran is not a field on the design; it is only visible as the governing
  // sentence it writes. It is read here rather than recomputed, so the two can
  // never disagree.
  if (d.governing.startsWith('no section fits the')) {
    return BeamVerdictResult(
      BeamVerdict.fail,
      'no section fits the headroom',
    );
  }

  if (line.inputs.firePeriodHours != CoverInputs.firePeriodHours) {
    return BeamVerdictResult(
      BeamVerdict.review,
      '${line.inputs.firePeriodHours!.toStringAsFixed(0)} h fire period: only '
      'the two-hour row is transcribed, so no cover was checked against it',
    );
  }

  if (!covers.beamWidthOk) {
    return BeamVerdictResult(
      BeamVerdict.review,
      'the width is ${covers.beamWidthMm.toStringAsFixed(0)} mm against the '
      '${covers.beamMinimumWidthMm.toStringAsFixed(0)} mm the cover table asks '
      'for',
    );
  }

  return const BeamVerdictResult(
    BeamVerdict.pass,
    'every check that ran passed',
  );
}
