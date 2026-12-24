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

## The column reaction: what the sheet does and what the app does

Read from b501m (sha256 3d493528...) cell by cell, Dec 24.

- **The same building.** Layout B19:B21 = 5, 5, 5 and D19:D20 = 6, 6 with nx = 3,
  ny = 2; Loads C34 = 12.853 kN/m2. That is the app's default model exactly, so
  every percentage in this note is between two models of the same geometry and
  the same load.
- **The interior slab share is right.** Beams P14 (line 1, span 1) = 42.8433 and
  P8 (line 0, span 1) = 21.4217, so the interior line's share is exactly twice
  the edge panel's. The app's 42.84 matches it.
- **The line load differs only by the beam's self weight.** AC14 + AD14 = 46.4309
  against the app's 45.99; the 0.44 is AB14 = 2.5625 for his 500 deep section
  against the app's 2.25, times 1.4.
- **His pattern envelope is sound.** A case is ten rows; each span's load is
  either the dead 35.7642 or the dead plus live 46.4308, all 64 combinations are
  present including the all-loaded one, and the reaction is the standard
  wL/2 +- (M_left - M_right)/L. Row 1363+10k holds each span's right reaction and
  row 1364+10k its left reaction.
- **His column reaction carries no reaction factor.** Calc D101 = C97 + D96 and
  C501 = B497 + C496 are sums of MAX-over-patterns reaction rows; nothing on the
  path to Columns O131 multiplies by Beams AE. The app multiplies its envelope by
  the factor before the column sees it (0.767 on the interior X line, 0.890 on
  the Y line).

**Unexplained, and left open on purpose:** the app's envelope at C8's X support
is 276.0 against his 200.563, before either side's factor. Which column of his
Calc block belongs to which span cannot be settled on this model, because all
three spans carry the same load and the row semantics only name a span's left and
right reaction, not the span. Until that is settled, nothing here says his sheet
is wrong.
