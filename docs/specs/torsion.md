# Torsion

Where every number comes from, and what is not built yet.

The workbook carried a torsion calculator in `Inputs` rows 171..195 (solid
section) and 330..344 (hollow), and `Beams` columns CZ/DA..DI read a torsion
moment. The app had only a flag: any torsion turned the stirrup row into
REVIEW. `lib/torsion_engine.dart` is the design, transcribed from those cells
and wired into the beam engine.

## The numbers and their sources

| Quantity | Expression | Source | Status |
| --- | --- | --- | --- |
| x1, y1 | b, h less 2(cover + phi_st/2) | Workbook `Beams!DA8` | transcribed |
| A_oh, p_h | x1 y1, 2(x1+y1) | Workbook `Beams!DA8`, `DB8` | transcribed |
| t_e | A_oh/p_h; hollow: min(A_oh/p_h, wall) | Workbook `Beams!DC8`, `Inputs!C340` | transcribed |
| q_tu | M_tu / (2 A_o t_e), A_o = 0.85 A_oh, t_e = A_oh/p_h | **Eq. 4-57, p. 4-43** (read); the workbook computes the same expression in `Beams!DD8` | verified |
| q_u | taken from the shear engine | Workbook `Beams!BM8` | the same number the shear row prints |
| q_u,max | MIN(0.7 sqrt(fcu/gamma_c), 4.4) | ECP 203-2025 Eq. 4-27, Table 4-3, p. 4-19 | read |
| combined, solid | root(q_u^2 + q_tu^2) <= q_u,max | Eq. 4-58 | read |
| combined, hollow | q_u + q_tu <= q_u,max | Eq. 4-59 | read |
| q_cu (torsion) | MIN(q_cu/2, 0.12 sqrt(fcu/gamma_c)); hollow 0.16 sqrt | Eq. 4-30, p. 4-21; Eq. 4-29, p. 4-19 | read; the hollow reading is marked REVIEW in the workbook itself |
| ignore limit | 0.06 sqrt(fcu/gamma_c) | **Eq. 4-28, p. 4-18**, applied by **cl 4-2-3-2 (e), p. 4-44** | verified: the number is printed in the code |
| A_str/s | T x 10^6 / (1.7 x1 y1 f_yst/gamma_s) | Workbook `Inputs!C189` | transcribed |
| A_str/s,min | b / (6 f_yst) | Workbook `Inputs!K189` | transcribed |
| total A_sv/s | MAX(2 A_str/s + shear, 0.4 b/f_yst) | **Eq. 4-62**: (2 A_str + A_st) >= 0.4 s b / f_yst, per millimetre | verified |
| s_max | MIN(p_h/8, 200) | **cl 4-2-3-3, p. 4-46** (read); the workbook labels the same limit Eq. 4-61 | verified |
| A_sl (first form) | A_str/s x p_h x f_yst / f_y | **Eq. 4-63-a, p. 4-46** | verified |
| A_sl (second form) | MAX(0, 0.4 sqrt(fcu/gamma_c) b h / (f_y/gamma_s) - the first form) | **Eq. 4-63-b, p. 4-47** | verified: the scan settles the sign as a subtraction, and the workbook computes it the same way |
| A_sl | the greater of the two | Eq. 4-63-a and 4-63-b | verified |
| smallest longitudinal bar | max(stirrup spacing/15, 12 mm) | **p. 4-47** | verified, and enforced: a smaller bar is refused |
| a bar in every corner | mandatory | **p. 4-47** | verified |
| perimeter spacing of the longitudinal bars | 300 mm | Workbook `Inputs!C723` | **not** cl 4-2-3-3 (that clause sets the stirrup spacing); the clause behind 300 mm has not been identified |
| hook | closed loop, 135 degrees into the core, tail max(10 phi, 75) | detailing requirement; tail from `Beams!BV8` | the 135-degree clause number was **not recorded**, so the shape is a requirement with an origin, not a citation |
| extension | at least d past the section where torsion stops | engineering origin | anchorage itself: REVIEW, Ld (Table 4-9) is not in the app |

A clause number that was not read off the print is never printed as one. Every
number carries one of four kinds, and the screen marks it with its own colour
and symbol:

| Kind | Mark | What it means |
| --- | --- | --- |
| verified clause | green, filled circle | a clause read off the printed code, with its page |
| clause from the workbook, not verified | amber, half circle | the number is in his workbook (or an earlier reading) and has not been checked against the print in this build |
| workbook value | blue-grey, open circle | a value or formula from his file: not a clause, and not dressed as one |
| engineering origin | violet, diamond | no clause behind it; this app chose it |

The four are the point: "I do not know" is only useful information when it says
which kind of not-knowing it is.

## What his sheet does, and does not do

No beam in the workbook carries a torsion moment: `M_tu` is a hard zero in all 84
rows and the torsion block in the Loads sheet is empty. **So `A_sl = 0` there is
correct, not a violation.**

The defect is the input path: column `DM` carries two different formulas, rows 8
to 24 gate on Eq. 4-28 and add `DM/2` to the steel, rows 25 to 91 do neither. A
torsion moment entered in a row from 25 up would be computed and shown and never
added to the reinforcement. That is his sheet's to fix, and the app says exactly
that rather than calling the sheet non-compliant.

## The detail, not only the check

The design returns what a detailer needs and what the schedule prints:

| Item | What it is |
| --- | --- |
| closed stirrup | T bar, spacing, count over the region, one stirrup's cut length (loop plus two hooks), weight |
| longitudinal bars | count around the perimeter, one bar's length (region + d + Ld), weight |
| clear spacing | perimeter spacing less one bar, not under 8 mm (Table 4-5), perimeter spacing not over 300 mm |

They enter the schedule as their own two marks, `-S2` (closed stirrup) and `-T2`
(longitudinal), never merged with the shear or bending steel. `beamBarSchedule`
in `lib/bar_schedule.dart` builds the whole list, and a test holds it to the rule
that matters: **a beam with a torsion design and a schedule without its two marks
fails**.

### Where the spacing comes from, printed

The design prints the decision rather than only the answer:

| Row | Value here |
| --- | --- |
| s from the steel required | 223.6 mm |
| s_max from p_h/8 | 158.5 mm (p_h = 1268 mm at cover 25 and T8 links) |
| s_max, the code ceiling | 200 mm |
| spacing, after rounding down | **150 mm** — rounded down to a 25 mm step, which is this app's detailing rule and not a code value |

Both limits are checked and the closer one governs; the rounding is named as an
engineering origin, so a 150 mm spacing is never read as a clause value.

### Why A_sl provided is larger than A_sl required

A_sl required is 516.5 mm2 here: Eq. 4-63-b governs, and it is
0.4 sqrt(fcu/gamma_c) b h / (f_y/gamma_s) = 642.9 mm2 less the 126.3 mm2 of
Eq. 4-63-a. The provided area is 1005 mm2 (5 T16) because the 300 mm perimeter
limit needs five bars and the beam's diameter is T16; five T12 bars would give
565 mm2 and still satisfy both. The row prints that comparison.

### The bar length, in two stages

`bar length, region plus d` = 5.459 m is settled. `bar length, plus Ld` = 0.800 m
comes from Table 4-9 and is marked unverified, and the total is printed as the
sum of the two so a detailer can see which part is which.

Worked example, 250 x 500, T = 5.00 kN.m, 5 m, closed T10, longitudinal T16:
34 closed stirrups at 150 mm, 1.468 m each, 30.77 kg; 5 T16 at 6.259 m,
49.39 kg; clear spacing 237.6 mm. Torsion steel 80.16 kg of a 121.60 kg beam
schedule.

## The clause map, in one place

| Step | Equation or clause | Page |
| --- | --- | --- |
| torsional shear stress | Eq. 4-57: M_tu / (2 A_o t_e), A_o = 0.85 A_oh, t_e = A_oh/p_h | 4-43 |
| stress ceiling | Eq. 4-27, Table 4-3: q_u,max = MIN(0.7 sqrt(fcu/gamma_c), 4.4) | 4-19 |
| combined, solid | Eq. 4-58: root(q_u^2 + q_tu^2) <= q_u,max | — |
| combined, hollow | Eq. 4-59: q_u + q_tu <= q_u,max | — |
| concrete torsion stress | Eq. 4-30: MIN(q_cu/2, 0.12 sqrt(fcu/gamma_c)); hollow Eq. 4-29: 0.16 sqrt | 4-21 / 4-19 |
| may torsion be neglected | Eq. 4-28: 0.06 sqrt(fcu/gamma_c), applied by cl 4-2-3-2 (e) | 4-18 / 4-44 |
| stirrup steel | workbook `Inputs!C189`; the clause number for this form is not established | — |
| stirrup floor and total | Eq. 4-62: (2 A_str + A_st) >= 0.4 s b / f_yst | — |
| stirrup spacing | cl 4-2-3-3: MIN(p_h/8, 200) | 4-46 |
| longitudinal steel | Eq. 4-63-a and Eq. 4-63-b (the second is a subtraction floored at zero) | 4-46 / 4-47 |
| detailing | a bar in every corner; smallest bar max(spacing/15, 12 mm) | 4-47 |
| clear spacing | Table 4-5: not under 8 mm, perimeter spacing not over 300 mm | — |

## When a beam needs torsion steel, and when it does not

- **No torsion moment**: no torsion steel. That is his workbook's state: `M_tu`
  is zero in all 84 beam rows.
- **Below the limit**: q_tu under 0.06 sqrt(fcu/gamma_c) (Eq. 4-28, applied by
  cl 4-2-3-2 (e)) — torsion may be neglected, no torsion steel. For the
  250 x 500 beam that is a torsion moment under **2.591 kN.m**.
- **Above the limit**: closed stirrups plus additional longitudinal steel, both
  designed, both in the schedule.
- **Above the ceiling**: combined stress over q_u,max (Eq. 4-58, or Eq. 4-59 for
  a hollow section) — the section is too small and the design refuses; more bars
  are not the answer.

## Balanced torsion, and the equivalent hollow section

A solid section may be checked as the equivalent hollow section the code allows:
the wall is `t_e = A_oh/p_h`, and the two stresses add instead of combining as a
root-sum-square. `equivalentHollowSection()` builds that check from the solid
one, so both run on the same numbers and the difference is the rule, not the
input.

On a 250 x 500 beam, 6.00 m, with an eccentric 40 kN load at midspan (e = 0.15 m):

| | solid | equivalent hollow |
| --- | --- | --- |
| q_tu | 0.311 N/mm2 | 0.311 N/mm2 |
| combined | 0.889 (Eq. 4-58) | 1.144 (Eq. 4-59) |
| verdict | PASS | PASS |

The steel is identical here, so the hollow check changes the stress ceiling and
nothing else. It is not always so: at T = 22.2 kN.m the solid check passes and the
hollow one refuses under Eq. 4-59, and a test holds that case.

## The torsion reaction at the support

`torsionSupportReactionKNm` gives the torsion a support takes from an eccentric
point load: `P e (L - a)/L` at the left, `P e a/L` at the right, summing to `P e`.
The stirrups at the support face are designed for that number, and a test holds
the sum and the midspan case.

## The type is the engineer's

- **Equilibrium torsion**: all of it is designed for. No reduction.
- **Compatibility torsion**: designed at the cracking moment T_cr (the same
  0.06 sqrt limit read as a moment), and the design prints what that did to
  each part of the steel in numbers. It is not always a saving: Eq. 4-63-b is a
  floor the torsion term is subtracted from, so a smaller torsion lowers the
  stirrups and can raise the longitudinal minimum.
- **No type named**: the design refuses. It never picks one and stays quiet.

## Hollow sections

`t_e = min(A_oh/p_h, wall thickness)`, the stresses add rather than combining
as a root-sum-square (Eq. 4-59), and the concrete stress is the uncracked
0.16 sqrt (Eq. 4-29).

## Slabs and walls

The same section arithmetic on a different element. The code writes these
clauses for beams, so the design says "engineering extension" in its own
reason line whenever the member is a slab or a wall.

## Checks

`test/torsion_cases.dart` holds 26 checks, run by `flutter test` and by
`dart run tool/torsion_check.dart` (no Flutter needed):

- the workbook's own worked example, number for number: q_tu 1.22377188623817
  (`Inputs!C183`), A_str/s 0.41208003669304 (`C189`), A_sl 410.46134009432467
  (`C195`), s_max 182.5 (`C192`);
- a hand-solved eccentric load, P e (L-a)/L and P e a/L, compared with the
  hand expression for q_tu;
- a beam with no torsion: every shear number unchanged, and no torsion design
  attached;
- over the limit: refused, FAIL, no steel printed, and the refusal names
  Eq. 4-58;
- no type named: refused, REVIEW, no spacing printed;
- the closed stirrup as a shape: the loop closes, both hooks are 135 degrees
  into the core at different corner bars, and every longitudinal bar sits
  inside the loop with the two radii clear;
- provided >= required at every steel call;
- q_cu enters **once**: the torsion limit is MIN(q_cu/2, 0.12 sqrt) and the
  shear excess is (q_u - that same value) x b / (f_y/gamma_s), held as inputs
  rather than only as the total, because the reported total was once wrong by
  exactly one extra halving of q_cu (0.687 was reported as 1.009).

## The report

`torsionReportLines(d)` in `lib/torsion_screen.dart` returns the whole section as
plain lines, ending with the verification count. It is built from the same rows
the card draws, and a test asserts that every number the engine printed appears
in it and that the last line is the count, so a report cannot print a table that
omits a number or drops the line that says how much of it is verified.

**The PDF report itself does not exist yet.** `packages/reporting` is an
interface stub, the app has no PDF dependency and no export screen. When it is
built, the torsion section prints `torsionReportLines`, not a retyped table.

## In the design pass, not only on the card

`BeamDesignInputs` now carries the torsion moment, its type, a hollow wall
thickness and the longitudinal bar. The section search uses them: a section that
cannot carry the torsion — refused, or without stirrup steel — **is not a
candidate**, so the app cannot size a beam and then bolt a failing torsion note
onto it. The torsion region is the longest span on the line, named rather than
taken from one span, and the beam row carries the count and the weight from it.

## Not built yet

- The torsion card exists in the beam line screen but has not been compiled or
  rendered: there is no Flutter toolchain in the environment it was written in.
  The torsion moment and type are `BeamDesignInputs` fields and screen
  parameters, not yet fields on the line or in the project store, so nothing
  types a torsion moment into the app yet.
- The PDF report, which would print `torsionReportLines`.
- Anchorage length of the longitudinal torsion bars (needs Ld, Table 4-9).
- The box-section inputs in the app's inputs screen.
