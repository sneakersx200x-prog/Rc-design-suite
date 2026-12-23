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
| q_tu | T x 10^6 / (2 x 0.85 A_oh t_e) | Workbook `Beams!DD8` / `Inputs!C183` | the clause number for this form is **not recorded** in the workbook, so none is printed |
| q_u | taken from the shear engine | Workbook `Beams!BM8` | the same number the shear row prints |
| q_u,max | MIN(0.7 sqrt(fcu/gamma_c), 4.4) | ECP 203-2025 Eq. 4-27, Table 4-3, p. 4-19 | read |
| combined, solid | root(q_u^2 + q_tu^2) <= q_u,max | Eq. 4-58 | read |
| combined, hollow | q_u + q_tu <= q_u,max | Eq. 4-59 | read |
| q_cu (torsion) | MIN(q_cu/2, 0.12 sqrt(fcu/gamma_c)); hollow 0.16 sqrt | Eq. 4-30, p. 4-21; Eq. 4-29, p. 4-19 | read; the hollow reading is marked REVIEW in the workbook itself |
| ignore limit | q_tu < 0.06 sqrt(fcu/gamma_c) | Workbook `Inputs!C188` | the workbook writes Eq. 4-28 but notes its wording was **not checked**; printed as a workbook value, marked REVIEW |
| A_str/s | T x 10^6 / (1.7 x1 y1 f_yst/gamma_s) | Workbook `Inputs!C189` | transcribed |
| A_str/s,min | b / (6 f_yst) | Workbook `Inputs!K189` | transcribed |
| total A_sv/s | MAX(2 A_str/s + shear, 0.4 b/f_yst) | Eq. 4-61 with the Eq. 4-62 floor | read |
| s_max | MIN(p_h/8, 200) | Eq. 4-61 | read |
| A_sl | MAX(Eq. 4-63-a, Eq. 4-63-b) | Eq. 4-63-a; Eq. 4-63-b, p. 4-47 | read; 4-63-b matches the scan |
| perimeter spacing | 300 mm | Workbook `Inputs!C723` | clause behind it not recorded |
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

## Not built yet

- The screen: the app has no torsion card and no per-beam torsion type field
  yet. The engine is wired into the beam engine, but the beam line screen still
  prints the old sentence.
- Anchorage length of the longitudinal torsion bars (needs Ld, Table 4-9).
- The box-section inputs in the app's inputs screen.
