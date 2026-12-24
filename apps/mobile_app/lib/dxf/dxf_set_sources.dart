// What the set may draw, and whether the engineer has actually set it.
//
// The cap, the combined footing and the stair are each held in one place: their
// project object's single instance. None of the three is written into the
// project store yet, so a set that drew all three would put a starter cap, a
// starter footing and a starter flight - numbers an engineer never entered - on
// a shop drawing beside his real columns.
//
// So the set reads the same single source the screens read, and asks one
// question: has the engineer set this? Each project object answers it with a
// flag that only its own update path writes.
//
// It used to answer by comparing the input to the starter literal with
// `identical()`. That holds only while the input is the canonical const the
// project opens with: the first copy built at run time - the starter numbers
// rebuilt, or a project grade put on the object - reads as «he set this», and
// the set then draws a cap or a footing nobody entered, with nothing failing.
// A reference test that cannot fail until it is wrong is worse than none.

import '../combined_footing_project.dart';
import '../pile_cap_project.dart';
import '../stairs_project.dart';

/// True once the engineer has changed the cap away from its starter numbers.
bool pileCapIsSet() => PileCapProject.shared.edited;

/// True once the engineer has changed the combined footing and its design can
/// be built.
///
/// It used to be `edited` alone, and the set then unwrapped
/// `CombinedFootingDesign.tryFrom(input)!`: an edit that left the pressure or a
/// grade out passed the predicate and crashed the export. The predicate and the
/// builder ask the same question now, so nothing downstream can reach that null.
bool combinedFootingIsSet() =>
    CombinedFootingProject.shared.edited &&
    CombinedFootingProject.shared.input.missing.isEmpty;

/// True once the engineer has changed the flight.
///
/// Not an identity test against a constant any more: the app puts the project's
/// grades on the flight before it is designed, so the object is never the
/// untouched literal. The flag is set by the screen's own edit and by nothing
/// else.
bool stairIsSet() => StairsProject.shared.flightEdited;
