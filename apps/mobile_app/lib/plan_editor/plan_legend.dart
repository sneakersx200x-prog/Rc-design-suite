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
enum PlanLegendSymbol { wall, column, beam, opening }

class PlanLegendEntry {
  const PlanLegendEntry(this.symbol, this.label);
  final PlanLegendSymbol symbol;

  /// The word printed beside the symbol. It is a drawing word, not a sentence:
  /// a key is read at a glance.
  final String label;
}

/// The key for this drawing, in the order the elements were built: the walls,
/// the columns, the members above the slab, the holes in it.
List<PlanLegendEntry> planLegend(PlanDoc doc) => [
      if (doc.walls.isNotEmpty)
        const PlanLegendEntry(PlanLegendSymbol.wall, 'WALL'),
      if (doc.columns.isNotEmpty)
        const PlanLegendEntry(PlanLegendSymbol.column, 'COLUMN'),
      if (doc.beams.isNotEmpty)
        const PlanLegendEntry(PlanLegendSymbol.beam, 'BEAM above slab'),
      if (doc.openings.isNotEmpty)
        const PlanLegendEntry(PlanLegendSymbol.opening, 'OPENING'),
    ];
