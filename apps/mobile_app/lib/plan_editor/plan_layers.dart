// The drawing's layers: one per kind of thing, and an element knows its own
// layer from the moment it is drawn.
//
// A layer is not a screen filter. It is part of the element: a wall drawn on
// the walls layer stays on it when the drawing is saved, and moving a wall to
// another layer moves it in the project's own row, so opening the drawing again
// finds it where it was put. A layer that only hides things on the screen is a
// layer that forgets.

/// The layers a drawing carries. The last three have no element yet: they are
/// here so the list is one list, and the screen says which of them is empty.
enum PlanLayer {
  walls('WALLS'),
  columns('COLUMNS'),
  beams('BEAMS'),
  slabs('SLABS'),
  openings('OPENINGS'),
  dimensions('DIMENSIONS');

  const PlanLayer(this.label);

  /// The name printed on the sheet and on the layer chip.
  final String label;

  /// The layer an element of this kind is drawn on. Beams, slabs and openings
  /// have no element yet, so nothing is drawn on them.
  static PlanLayer ofId(String id) => switch (id) {
        'C' => PlanLayer.columns,
        _ => PlanLayer.walls,
      };

  static PlanLayer? byLabel(String label) {
    for (final l in PlanLayer.values) {
      if (l.label == label) return l;
    }
    return null;
  }
}
