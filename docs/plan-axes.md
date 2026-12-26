# The plan sheet: axes, and correcting a drawing

Written against the plan editor on `pe-merged` (commits `7febbf1e`, `c0a0b25b`).
Every number here is read from the code and its tests, not estimated.

## The axes are generated, not drawn

A plan that goes to site is set out from a grid: letters one way, numbers the
other, and every wall and column named by the two axes it sits between. Without
it a fixer sets out from dimensions alone, and two dimensions that cross a room
are two measurements rather than a reference.

The axes on this sheet are read off the drawing. `PlanAxes.of(doc)` walks the
members of the storey being drawn and keeps the grid lines they lie along:

| Member | What it says |
| --- | --- |
| A wall running east-west | one horizontal axis, at its own y |
| A wall running north-south | one vertical axis, at its own x |
| A wall at an angle | nothing: it lies along neither family |
| A column | both of its own lines, because a column is a point |
| A wall off the grid | nothing: a line at 0.10 m is not a grid line |

Labels are automatic: `A`, `B`, … `Z`, `AA` in one direction and `1`, `2`, `3` in
the other, ordered by coordinate so the drawing never has two A's.

**Why they are not drawn by hand.** The snap grid already knows the lines the
drawing is on: it is what makes a wall land on a line in the first place. A
second, hand-drawn set of axes is the same fact entered twice, and the first time
the two disagree the drawing is wrong with nothing to say which one to believe.
A user who wants a reference axis with no member on it is asking for an element,
not for a second way to record the grid; that is a separate feature and it is not
built.

### On the sheet

Each axis is a dashed line across the sheet with its name in a bubble at the
edge: letters at the top, numbers at the left. The bubble is at the edge rather
than at the end of the drawing so the name is in the same place at every zoom.

### In the DXF

The axes are the `AXES` layer (colour 4), the lines and the bubbles. The sheet is
laid out to hold their **900 mm** overshoot, which shifts every coordinate in the
file by 900 mm — and is why the two overall dimensions are computed from the
members' own extent and not from the sheet's. A dimension that measured the
overshoot would set the building out 1.8 m too wide. `zz_plan_dxf_test` reads the
dimension's definition points (group 13/14), not the file's text, so the check
survives a change in how the number is printed.

## Correcting a drawing at its corners

A wall drawn a metre short is the same wall. `PlanDoc.withEndpoint(id, start:,
at:)` moves one end and holds the other; the id, the thickness and the storey are
untouched, so the project's row and the 3D are the same member in a new place.

On the sheet, in SELECT, a finger that lands on a corner picks up the corner and
a finger that lands on the body of the member moves the whole of it. The corner
is asked first: it is inside the member, and a finger on the end of a wall is
correcting the wall, not sliding it.

A zero-length run is refused, and a corner put back where it was is not an edit.

### One gesture, one undo

Every gesture in the plan editor is one edit: `PlanHistory.liveBegin` on the
first frame, `live` for each frame, `liveEnd` at the end, and `liveEnd` drops the
entry when nothing moved. A corner drag is the same, with the base document taken
when the finger lands, so the point follows the finger rather than accumulating
frames — a drag summed frame by frame drifts, and a corner that drifts is a
corner the user did not put there.

Both drags land on the drawing grid (the snap step, 0.25 m by default), for the
same reason: a corner at 4.037 m is a corner nothing lines up with.

## Picking several members

Picking several is a mode, turned on by the `PICK` chip at the head of the layer
row, and the chip carries the count (`PICK 3`). It is a mode rather than a
gesture because a tap that adds to a set and a tap that picks are different
gestures, and a drawing that guessed between them would pick the wrong member
half the time.

In the mode:

- a tap on a member adds it or takes it out, and the member is drawn as picked;
- a drag that starts on a picked member moves **all** of them, snapped to the
  grid, as one edit — one undo takes the set back;
- the eraser takes the picked set, not the member under the finger: a tap that
  deleted one of five would leave four the user thought were gone.

A down on a member that is not picked yet does not start a drag, so the tap
reaches the screen and adds it. `PlanDoc.moveMany` moves runs, columns and holes
by the same delta in one copy of the document.

## Tests that hold this

| File | What it holds |
| --- | --- |
| `test/zz_plan_axes_test.dart` | generation, labels past Z, off-grid and angled members, the `AXES` layer, the layout, a golden of the sheet |
| `test/zz_plan_edit_test.dart` | one end moves and the other holds, same id/thickness/storey, zero length refused, a corner dragged through the screen and one undo |
| `test/zz_plan_joints_test.dart` | a corner closes to the far faces, a T stops at the near face, parallel and short walls are not joined, the file's coordinates |
| `test/zz_plan_multiselect_test.dart` | the delta reaches runs, columns and holes; a set dragged and taken back by one undo; the eraser takes the set |
| `test/zz_plan_dxf_test.dart` | the file read back: units, layers, wall thickness, dimensions measured from the building |
