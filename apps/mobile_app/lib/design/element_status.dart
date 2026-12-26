// One vocabulary for an element's state, so every screen says the same thing.
//
// Each screen used to decide its own word for the badge at the top: NUMERIC
// here, PASS there, REVIEW elsewhere, and two screens could describe the same
// result in two words that looked like two different findings. The words are
// now one list, the colours are one list, and a screen asks for a state rather
// than writing one.
//
// The order of precedence is the whole of the rule, and it is the one the slab
// screen worked out the hard way: an invalid input outranks everything, because
// nothing below it was computed; a failing check outranks a review, because a
// failure is a finding and a review is a question; a review outranks a working
// element, because a question the engineer has to answer is not a pass.

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../family_verdict.dart';
import '../slab_engine.dart';
import 'tokens.dart';
import 'widgets.dart' show MStatusKind, statusKindOf;

// ---------------------------------------------------------------------------
// Zero is a value here, and it is also how this app has written "nobody gave
// one". That double duty is the root of a family of defects, and the rule that
// ends it is a type rule:
//
//   **A value that can be absent is `null`, not `0`.**
//
// A `double` that means "the cover", "the area required", "the depth his rule
// allows" has no business holding 0 for "not entered". Where it does, every
// `x > 0 &&` in front of a verdict reads the absence as a small number, and the
// row either passes on a figure nobody computed or disappears without a word.
//
// Three states, and only three:
//
//   * the value is held and inside its limit         -> PASS
//   * the value is held and outside its limit        -> FAIL
//   * the value is not held, so nothing was compared -> PARTIAL
//
// **A condition on a value that was not computed is not a refusal and it is not
// silence: it is an incomplete check, and an incomplete check is PARTIAL, never
// a pass.** A row that cannot be computed says which number is missing and what
// it will check once the number is there. A `x > 0 &&` that skips a verdict, a
// row or a sentence is the shape to look for; the twelve sites found on
// 26 Dec 2026 were all one of them, and six were real.
//
// Where a guard really is a division guard - the denominator is the value and
// zero would divide by it - it stays, and it is written as `<= 0` and returns
// "not computed" rather than skipping in silence.
// ---------------------------------------------------------------------------

/// Where an element stands, in the only words the app uses for it.
enum ElementStatus {
  /// Built, and its numbers come from its own engine.
  working('WORKING', 'شغال'),

  /// Built in part: what it does not do is named on the screen.
  partial('PARTIAL', 'جزئي'),

  /// Computed, with a question the engineer has to answer before it counts.
  review('REVIEW', 'مراجعة'),

  /// A check that came out failing.
  fail('FAIL', 'راسب'),

  /// A required input is missing or refused, so nothing under it was computed.
  invalid('INVALID INPUT', 'مدخلات ناقصة'),

  /// The project holds nothing of this kind yet. Not a fault and not a missing
  /// input: there is no element to design, so there is nothing to say about it.
  empty('NO ELEMENTS', 'مفيش عناصر');

  const ElementStatus(this.en, this.ar);

  /// The English word. It is the same string every screen prints, so a reader
  /// who learns it once reads it everywhere.
  final String en;

  final String ar;

  String label() => tr(en);

  /// The colour, from the sheet palette: the three status colours carry the
  /// same meaning in both themes.
  Color colour(BuildContext context) {
    final p = context.palette;
    switch (this) {
      case ElementStatus.working:
        return p.pass;
      case ElementStatus.partial:
        return p.brand;
      case ElementStatus.review:
        return p.review;
      case ElementStatus.fail:
      case ElementStatus.invalid:
        return p.fail;
      case ElementStatus.empty:
        return p.muted;
    }
  }

  /// A panel's state from its design and from the clause behind it.
  ///
  /// A design that passes is WORKING only when nothing under it is still open.
  /// Eq 4-82 is the code's exemption from the deflection check, and it holds
  /// only while its five conditions do: a panel outside them has no thickness
  /// exemption, and until a deflection path is computed there is nothing that
  /// stands in its place. Calling that WORKING would tell the engineer the
  /// element is closed when a code check on it has never run.
  static ElementStatus forPanel({
    required ElementStatus design,

    /// Whether the clause that permits skipping the deflection calculation
    /// applies. It no longer turns a missing calculation into a pass: it is
    /// kept because the screens print it beside the badge, and a caller that
    /// stops passing it would lose that line.
    required bool clauseApplies,
    required bool hasDeflectionPath,
  }) {
    if (design != ElementStatus.working) return design;
    // A required check that was never performed cannot pass. The deflection of
    // a slab is a required check, so while no deflection path exists the panel
    // is PARTIAL whatever the thickness clause says: a badge that reads WORKING
    // on an unchecked panel is a claim the app has not earned, and an absent
    // check looks exactly like a passing one.
    if (!hasDeflectionPath) return ElementStatus.partial;
    // With a deflection path computed, the panel decides on that path and the
    // clause is only what let it skip a calculation nobody skipped.
    return ElementStatus.working;
  }

  /// The rule this file exists for, and the one every screen follows:
  ///
  /// **A condition on a value that was not computed is a MISSING CHECK, not a
  /// refusal.** `minimum > 0 && value >= minimum` looks like a guard and reads as
  /// a verdict: when the minimum is zero because the print carries no row, the
  /// expression returns false and the page paints a failure for a comparison
  /// nobody made. The three states are within, below, and nothing to compare -
  /// and the third is PARTIAL with its reason, never a fail.
  /// The state of an element from the family verdict its rows produced.
  ///
  /// OPEN becomes PARTIAL: the element ran and passed what it ran, but it
  /// disclaims its own model, so it is not a clean working element. A family
  /// with nothing in it is INVALID, because nothing was computed to pass.
  static ElementStatus fromFamily(FamilyVerdict v) {
    if (v.fail > 0) return ElementStatus.fail;
    if (v.review > 0) return ElementStatus.review;
    if (v.open > 0) return ElementStatus.partial;
    if (v.clean > 0) return ElementStatus.working;
    return ElementStatus.invalid;
  }

  /// The state of an element from the rows it computed: the worst row wins.
  static ElementStatus fromRows(List<Computed> rows) {
    if (rows.any((e) => e.state == Verification.invalid)) {
      return ElementStatus.invalid;
    }
    if (rows.any((e) => statusKindOf(e.value) == MStatusKind.fail)) {
      return ElementStatus.fail;
    }
    if (rows.any((e) => e.state == Verification.review)) {
      return ElementStatus.review;
    }
    return ElementStatus.working;
  }
}
