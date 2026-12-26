// What the drawing's lines mean, in one place.
//
// A dashed line is a beam to an engineer and nothing at all to somebody drawing
// his first plan, so the sheet carries a key. The key is built from what the
// drawing holds: an entry is there because an element of that kind is, and a key
// that lists a hole when the building has none is a key that invents one.
//
// The canvas and any sheet the drawing prints take their entries from here, so
// the screen and the paper cannot end up explaining the same drawing twice with
// two different words.

import 'plan_doc.dart';

/// One line of the key.
enum PlanLegendSymbol { slab, wall, column, beam, opening }

class PlanLegendEntry {
  const PlanLegendEntry(this.symbol, this.label, {this.note});
  final PlanLegendSymbol symbol;

  /// The word printed beside the symbol. It is a drawing word, not a sentence:
  /// a key is read at a glance.
  final String label;

  /// A sentence the line needs after the word, in smaller ink: which engine
  /// designs this member, say. It is a field of its own and not a tail glued
  /// onto [label], because a label that carries a sentence stops being a word
  /// read at a glance, and a glued pair reorders itself in a right-to-left
  /// layout: «BEAM above slab · you drew it: …» printed as «إ:ت رسمتها؛ …».
  final String? note;
}

/// The key for this drawing, in the order the elements were built: the walls,
/// the columns, the members above the slab, the holes in it.
List<PlanLegendEntry> planLegend(PlanDoc doc, {bool hasSlab = false}) => [
  // The slab the engine solves is the project's grid outline, and it was not
  // on the sheet at all: a man drawing a hole had nothing to put it in.
  if (hasSlab)
    const PlanLegendEntry(
      PlanLegendSymbol.slab,
      'SLAB · the project\'s grid outline',
    ),
  if (doc.walls.isNotEmpty)
    const PlanLegendEntry(PlanLegendSymbol.wall, 'WALL'),
  if (doc.columns.isNotEmpty)
    const PlanLegendEntry(PlanLegendSymbol.column, 'COLUMN'),
  if (doc.beams.isNotEmpty)
    // Two engines design beams, and a sheet that drew both as one dashed line
    // left him to remember which was which. The line he drew is a member the
    // Beams screen designs; the frame solves the grid's own beams, which are
    // not on this sheet.
    const PlanLegendEntry(
      PlanLegendSymbol.beam,
      'BEAM above slab',
      note: 'you drew it: the Beams screen designs it',
    ),
  if (doc.openings.isNotEmpty)
    const PlanLegendEntry(PlanLegendSymbol.opening, 'OPENING'),
];

/// The count over the sheet: one letter per kind, from one place.
///
/// The letter is a dictionary key, so an Arabic screen reads ح/ك/ع/ف and a
/// sheet reads W/B/C/O from the same entry. A letter typed into the screen is a
/// letter that stops matching the moment one of the two changes.
class PlanCount {
  const PlanCount(this.count, this.letter, {this.always = false});
  final int count;

  /// The key the letter is looked up by, and the letter itself where no
  /// dictionary is in force.
  final String letter;

  /// A kind that is always shown, so an empty sheet still says what it is.
  final bool always;

  bool get shown => always || count > 0;
}

List<PlanCount> planCounts(PlanDoc doc) => [
  PlanCount(doc.walls.length, 'W', always: true),
  PlanCount(doc.beams.length, 'B'),
  PlanCount(doc.columns.length, 'C', always: true),
  // V for a void, not O for an opening: an O in a count badge is read as a
  // zero, and "10" for one hole is a wrong count printed as a right one.
  PlanCount(doc.openings.length, 'V'),
];
