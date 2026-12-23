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
import '../slab_engine.dart';
import 'tokens.dart';
import 'widgets.dart' show MStatusKind, statusKindOf;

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
  invalid('INVALID INPUT', 'مدخلات ناقصة');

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
    }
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
