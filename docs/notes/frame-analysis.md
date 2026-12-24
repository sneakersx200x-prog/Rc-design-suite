# The frame analysis: what it is, what it is held to, what it does not do yet

Branch `feat/frame-analysis`, based on 92ca435.

## What was already there

The app already had a 2D direct-stiffness solver (`lib/frame_solver.dart`), a
plane frame per beam line (`lib/line_frame.dart`) and pattern loading
(`solveLineFrameEnveloped`). The column design already took each column's joint
moment from its own member end force at the joint, not from the beam's hogging.
The record of that is the app chat of Dec 22 07:56 and
`docs/column-convergence-baseline.txt`; the note that C8 designs at 600 mm is
from before it and is not true of this code.

## What this branch adds

1. **Nodal loads** in the 2D solver (`FrameLoad`). Before this a member with no
   span load could not be loaded at all, so a cantilever's tip could not be
   pulled. A load applied straight to a support is part of that support's
   reaction.
2. **The three hand calculations** (`test/frame_hand_calculation_test.dart`):
   a fixed-ended beam to 1e-9, a cantilever under a uniform load and under a tip
   point load to 1%, a portal frame to the slope-deflection closed form to 1%.
   The vertical sign of a nodal load is pinned against the member load's sign by
   a test, so the two cannot come to mean opposite things.
3. **Joint equilibrium** (`test/joint_equilibrium_test.dart`): every joint of a
   two-bay three-storey frame balances to 1e-6 of the largest moment there; a
   joint held against translation splits an applied moment in exact 4EI/L
   proportion; the column above and the column below split it 0.5/0.5 when they
   are alike and 2/3–1/3 when one is twice as stiff; on the app's own line frame
   every joint balances; and the old defect is a test - an interior column takes
   about 6 kN.m where the beam ends each carry about 80, and the test fails if
   the column is ever handed the beam's own end moment again.
4. **The null rule** (`test/column_analysis_required_test.dart`). The column
   design takes the frame set as an explicit input (`modelColumnDesign(...,
   analysis:)`). A column whose line is not in that set is refused and named in
   `ColumnsDesign.unanalysed`; it is not designed on a 0.0 moment, which is what
   the code did before. Every column is either designed or named, never both and
   never neither.
5. **A 3D space frame** (`lib/frame3d.dart`): six degrees of freedom per node,
   axial, bending about both local axes, torsion, per-degree-of-freedom
   supports, nodal loads. Held to a cantilever bending in each plane, an axial
   stretch, a torsional twist, a vertical member behaving like an identical
   horizontal one, a planar frame reproducing the 2D solver's answer to two
   parts in a thousand, and an unsymmetric plan sharing a lateral load between
   two columns of different stiffness.

## What the 3D frame does not carry yet

- **No slab diaphragm.** The tops of the columns are not tied together in plan,
  so a lateral load reaches only the members connected to it and the plan's
  torsional response is only as good as the members' own connectivity.
- **Not wired into the column design.** The design still reads the plane frames,
  which is the right model for gravity. Lateral design needs the diaphragm, the
  load cases from the wind and seismic modules, and a decision about which
  combinations the columns are designed on.
- **Nodal loads only.** A member's own uniform load is not in the 3D solver yet;
  a span load has to be carried to the ends by hand, which is exact for a
  member's end forces and not exact for its span moments.

## The number that matters

On the default model (5,5,5 by 6,6, five floors), `convergeColumns`:

| row | app | sheet, storey load before self weight (Columns P) | sheet, design axial (Columns AV) |
| --- | --- | --- | --- |
| C8-G1 | 500 x 500, Pu 2935.7, mx 12.38, my 13.05 | 2633.8 | 2897.1 |
| C8-G2 | 350 x 350, Pu 1121.8, mx 12.38, my 13.05 | 1000.6 | 1102.3 |

The middle column is the one the parity file carries as Pu, and it is not the
number to compare the app's Pu with: it is his factored storey load before the
column's own weight, which his sheet adds afterwards (Columns S, AU). Like for
like the app is 1.8 per cent above his design axial at C8-G2 (1121.8 against
1102.3), not 12 per cent. The per-floor reaction behind it is 576.90 against his
Columns O 562.49, 2.6 per cent.

The app's C8 is not 600 mm. Its upper group is one 50 mm step above the sheet's
300, and the reason is the axial it carries (1121.8 against 1000.6), not the
moment: the moment the frame gives it is smaller than the sheet's, because the
sheet uses ECP table 11-6's stiffness distribution and the app uses the frame.
Both routes are permitted by the code and each has to be used whole.
