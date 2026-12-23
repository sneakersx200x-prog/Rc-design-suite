# The standalone rigid frame, and its joint

Where every number comes from, and what is not built.

The engineer asked for a frame of his own: one bay wider than the building's,
a rigid (portal) frame, the column and the beam as **one element with continuous
reinforcement**, and a **monolithic joint designed to clause 6-6**. Nothing in
the workbook answers that, and nothing in the app did either: the workbook has
no frame analysis at all (`docs/analysis/module_catalog.md`, line 26: *"there is
no frame analysis beyond continuous-beam lines"*), and the app's nearest thing
is a beam line and the columns under it.

## What the frame is

One bay, one storey, two columns fixed or pinned at the base, a beam cast
through both joints. Solved by `lib/frame_solver.dart`, the same direct
stiffness solver the building's line frames use, so there is one solver in the
app and not two.

`lib/portal_frame_engine.dart` designs it; `lib/portal_frame_screen.dart` is the
screen; `test/portal_frame_test.dart` holds it to the closed form.

| Quantity | Expression | Source | Status |
| --- | --- | --- | --- |
| Joint moment, column and beam | slope-deflection on the solved frame | checked in the test against the closed form for a symmetric portal. The two top joints are **mirror images, so their rotations are equal and opposite**: the beam's end stiffness is `2 EI_b/L`, the column's is `4 EI_c/h`, and the joint's moment is `wL^2/12 x (4EI_c/h)/(4EI_c/h + 2EI_b/L)`. The closed form is axially rigid and the solver is not, so the test compares within one per cent | derived, and the test is the check |
| Q_uCol | the horizontal force at the joint | `lib/frame_solver.dart` returns member end forces in **global** axes, so on a vertical column index 4 is the horizontal force and index 1 is the gravity load. Using index 1 would put the whole column axial into the joint shear | read from the solver, and the spec records it because the solver's own comment says otherwise |
| E, concrete | 4400 sqrt(f_cu), N/mm2 | ECP 203-2025 | **not read in this pass** - it is the value the app already uses elsewhere; a page has not been cited for it here |
| Forces at the column face | axis moment less the shear over half the column depth | statics | the print puts the design forces at the face (6-6-2 item 1, fig. 6-29) but gives no expression; this is the statics that gets there |
| Beam bending and shear | the app's beam engine | ECP 203-2025 4-2-3, 4-2-2-1 | the same numbers the beam screen prints |
| Column M-N | the app's strain-compatibility curve | `lib/column_interaction.dart` | the same numbers the charts screen prints |

## The joint, clause 6-6

Title and pages, read off the print: **«٦-٦ وصلات الكمرات والأعمدة المصبوبة
ميلثياً»**, printed 6-64 to 6-68. Foundations (6-7) start on 6-69, so the clause
sits between the walls of 6-5 and the foundations.

The joint is **the part of the column that falls inside the beam's depth**
(6-6, printed 6-64). That is geometry, and the screen shades exactly that band.

| Quantity | Expression | Source | Status |
| --- | --- | --- | --- |
| Q_ujh, external joint | max of `(A_uR lambda f_y / gamma_s) - Q_uCol` and `(A_lR lambda f_y / gamma_s) - Q_uCol` | Eqs [6-57a], [6-57b], printed 6-65/6-66 | read |
| Q_ujh, internal joint | the same two equations with both sides' steel added | Eqs [6-57a], [6-57b] | read; not reachable from a single-bay frame, which has no internal joint |
| lambda | 1.00 for type (1), 1.25 for type (2) | 6-6-2 item 4 | read. Not 1.5: that is the shear wall factor of 6-8-3, a different factor |
| b_j | min(`b + 2 c_2`, `b + 2 x`) | 6-6-2 item 6, fig. 6-30 | read |
| A_j | `b_j c_2` | 6-6-2 item 6 | read |
| k_j | table (6-15), printed 6-67 | 6-6-2 item 7 | read, all six rows |
| Q_ujmax | `k_j A_j sqrt(f_cu / gamma_c)` | Eq [6-58] | read |
| Confinement | the beam's area not less than 0.75 of the joint face opposite it | 6-6-2 item 7 | the sentence does not name the area; this reads it as `A_j` and the screen prints both numbers |

### Two readings the print leaves to the figure

1. **x in b_j.** "the smaller vertical distance from the beam's face to the
   column's edge". Read from the geometry: with the beam inside the column's
   depth, `x = (c_2 - h_b) / 2`; with the beam deeper than the column, `x = 0`.
   On a 250x600 beam in a 500 deep column that gives `b_j = 250`, the beam's own
   width, which is what figure 6-30 draws.
2. **The 0.75 condition's area.** Read as `A_j`. The alternative reading is the
   column's own section `b c_2`. They differ by the ratio `b_j / b`.

Both are printed on the screen as numbers, so an engineer who reads the figure
differently can see which one moved.

## The continuous cage

The engineer's requirement, in his words: the column and the beam are one
element and the steel runs on from the column into the beam. The engine
therefore does not design a lap at the joint: it checks that the bar the design
chose is **anchored** through the joint, at the development length of 4-2-5-4.

| Quantity | Expression | Source | Status |
| --- | --- | --- | --- |
| L_d | `alpha beta eta (f_y / gamma_s) / (4 f_bu) phi` | 4-2-5-4, Eq [4-66], printed 4-50 | read, in `lib/development_length.dart` |
| eta | 1.30 for a horizontal tension bar with more than 300 mm of concrete cast below it; 1.00 otherwise | Eq [4-66], printed 4-50 | read. The beam's top bar is the 1.30 case, so a 16 mm bar at f_y 400 / f_cu 30 needs **1011 mm**, not the 778 mm eta = 1.00 would give |
| the permitted reduction | `A_s required / A_s provided`, never below the floor | 4-2-5-4 | read; applied, and printed next to the unreduced length |
| cover | not less than `2 phi` | 4-2-5-4-1 | read |
| alpha, a 90 degree hook | 0.75 in tension, 1.00 in compression | table (4-7), printed 4-52 | read. A hook takes the 16 mm bar from 1011 to 758 on the equation, 517 after the reduction, and the 40 phi floor of 4-2-5-4-ج puts it at 640 |
| bend diameter | 4 phi for a 240 grade, 6 phi up to 25 mm on a high grade, 8 phi from 25 | notes to table (4-7) | read |
| the bar's end | not less than 150 mm from the support's axis | 4-2-5-4-7-أ, printed 4-56 | read; the bar ends at the column's face, half its depth from the axis |
| f_bu | `0.30 sqrt(f_cu / gamma_c)` | Eq [4-67], printed 4-51 | read |
| floor | 40 phi or 300 mm for a deformed bar | 4-2-5-4-ج, printed 4-51 | read |
| offered through the joint | the column's depth less the cover | geometry | statics, not a clause |
| offered into the beam | the beam's depth less the cover | geometry | statics, not a clause |

The hook is computed, not promised: alpha 0.75 in Eq [4-66] for a 90 degree
bend, the permitted reduction, and the floor, so the screen prints a number for
it beside the straight one. When neither fits, the screen says what would: the
column's depth that would work, the largest bar that would work, and the
reduction that is already applied.

**The clause number, settled:** anchorage is **4-2-5-4** (printed 4-50 to 4-58),
with the floors in **4-2-5-4-ج**; 4-2-5-3 is moment redistribution on printed
4-47 and has nothing to do with this. An earlier draft of this note cited 4-2-5-3
and that was wrong.

**Clause 6-6 says nothing about anchorage or about the bars running on.** It
computes the joint's shear and nothing else; anchorage is chapter four's. So no
condition of 6-6 is laid on the cage, and the joint's depth is used here only as
the length the print's own definition of the joint gives the bar.

## Not built, and why

- **Type (2) frames need 6-8-2-3 as well.** 6-6-2 item 8 sends a ductile frame's
  joints to the ductility clauses, and printed 4-52 says the ductile
  requirements live at the printed "8-2-2-8-6" (6-8-2-2-8 by the reversal rule,
  still to be confirmed). Those pages are not read here, so a type (2) frame
  gets lambda = 1.25 and **not** the ductile detailing. The screen says type
  (2); it does not pretend to detail one.
- **Minimum column and beam sizes are outside 6-6.** They live in 6-8-2-3 and
  6-8-3-3; not read.
- **The print's reference "(4-2-02-8-6)" is printed with its groups reversed.**
  Reversing gives 6-8-2-4, which is still unconfirmed. It is cited nowhere.
- **Second order.** The frame is solved first order, small displacements. The
  column's slenderness and the additional moments of 6-4-5 are the column
  engine's own question, not this frame's.

## The comparison with the workbook

The workbook has no rigid frame, so there are no frame numbers to compare
against. The honest comparison is the one that exists: the same beam and the
same column designed by the app's own screens, which the workbook does design,
for the actions this frame gives them. Those two numbers are printed on the
frame's screen and come from the same engines the beam and column screens use,
so they cannot drift.
