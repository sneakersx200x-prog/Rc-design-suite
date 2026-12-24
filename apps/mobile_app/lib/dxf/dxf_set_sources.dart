// What the set may draw, and whether the engineer has actually set it.
//
// The cap, the combined footing and the stair are each held in one place: their
// project object's single instance. None of the three is written into the
// project store yet, so a set that drew all three would put a starter cap, a
// starter footing and a starter flight - numbers an engineer never entered - on
// a shop drawing beside his real columns.
//
// So the set reads the same single source the screens read, and asks one
// question: is this still the untouched starter? The starter is the same const
// instance the project opens with, so an untouched element is identical to it
// and the answer needs no new state and no storage. The moment a screen sets a
// value, the element joins the set.

import '../combined_footing_engine.dart';
import '../combined_footing_project.dart';
import '../pile_cap_engine.dart';
import '../pile_cap_project.dart';
import '../stairs_project.dart';

/// True once the engineer has changed the cap away from its starter numbers.
bool pileCapIsSet() =>
    !identical(PileCapProject.shared.input, const PileCapInput());

/// True once the engineer has changed the combined footing.
bool combinedFootingIsSet() => !identical(
  CombinedFootingProject.shared.input,
  const CombinedFootingInput(),
);

/// True once the engineer has changed the flight.
///
/// Not an identity test against a constant any more: the app puts the project's
/// grades on the flight before it is designed, so the object is never the
/// untouched literal. The flag is set by the screen's own edit and by nothing
/// else.
bool stairIsSet() => StairsProject.shared.flightEdited;
