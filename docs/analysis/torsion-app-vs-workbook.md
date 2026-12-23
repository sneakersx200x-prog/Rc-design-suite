# Torsion: the app against his workbook, number for number

The same beam, designed both ways. App: `lib/torsion_engine.dart` (build of this
branch). Workbook: `Inputs` rows 171..195 and the `Beams` columns CZ/DA..DI of
build311.

Section 250 x 500 mm, cover 25 mm, T8 links, fcu 30, fy 400, f_yst 240,
q_u = 0.8332 N/mm2 (his Beams row 8), T = 5.00 kN.m, equilibrium torsion.

| Item | App | Workbook | Difference |
| --- | --- | --- | --- |
| x1, y1 (stirrup centreline) | 192, 442 mm | 192, 442 mm (`DA8`) | none |
| A_oh | 84,864 mm2 | 84,864 mm2 (`DA8`) | none |
| p_h | 1,268 mm | 1,268 mm (`DB8`) | none |
| t_e | 66.93 mm | 66.93 mm (`DC8`) | none |
| q_tu | 0.5178 N/mm2 | 0.5178 N/mm2 (`DD8`) | none |
| combined stress | 0.9828 <= 3.1305 (Eq. 4-58) | same (`DE8` against `qu_mx`) | none |
| A_str/s required | 0.1661 mm2/mm | 0.1661 mm2/mm (`C189` formula) | none |
| s_max | 158.5 mm | 158.5 mm (`MIN(p_h/8, 200)`) | none |
| stirrups | T10 closed at 150 mm, 1.047 provided | T10 at 150 mm, 1.047 | none |
| **A_sl** | **517 mm2, as 5 T16** | **not computed: 0** | **the app designs steel his sheet leaves out** |
| Ld (Table 4-9) | 800 mm (50 phi at fcu 30, fy 400) | `ld_tens` gives the same 50 phi | none |
| extension past the torsion region | d + Ld = 1,259 mm | not computed | the app adds it |

## What this means when comparing the two

1. **A_sl has no counterpart in his sheet, and the sheet asks for it.** It carries a
   300 mm perimeter-spacing input for the longitudinal torsion bars
   (`Inputs!C723`) and computes `A_sl = 0` in the Beams sheet: the input is there
   and the result is nothing. Eq. 4-63 sets the minimum A_sl for a section with
   torsion, so a beam there carries no longitudinal torsion steel at all. The `Beams` sheet has a column
   labelled longitudinal (`DN`), but it compares the *stirrup* minimum
   `b/(6 f_yst)` with `A_str/s`; it never forms `A_sl` from Eq. 4-63. A beam with
   torsion in his workbook therefore prints stirrups and no longitudinal
   torsion steel. The app's A_sl is new steel, not a disagreement about a
   number.
2. **Everything before A_sl matches exactly**, so a row that differs between the
   two is either A_sl or the anchorage, and nothing else.
3. The shear stress q_u is taken from the beam engine rather than recomputed, so
   the number the torsion check combines is the number the shear row printed.

## Still open

- The ignore limit `q_tu < 0.06 sqrt(fcu/gamma_c)`: the workbook carries the
  value and notes that Eq. 4-28's wording was never checked against the print.
  The app prints it as a workbook value, marked REVIEW. It decides whether
  torsion steel is required at all, so it needs the printed clause.
- The 135-degree hook: the shape is implemented and tested, but the clause
  number behind the angle was not recorded, so the app calls it a detailing
  requirement with an origin rather than a citation.
