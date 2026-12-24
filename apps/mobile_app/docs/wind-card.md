# The wind card — ECP 201-2012, chapter 7

The page an engineer can review without reading Dart. Every number here is in
`lib/wind_tables.dart` with its page, and every check in `lib/wind_gates.dart`.

**Source:** ECP 201-2012, chapter 7, printed pp. 81–107 and annex 7-A p. 104.
Nothing in this card comes from ECP 203 or from annex 2-4, and chapter 7 is in
kilonewtons throughout: **kN/m²** for a pressure and **kN** for a force. The
1 kgf = 10 N simplification of annex 2-4 belongs to another chapter and is not
used anywhere on this page.

---

## 1. The chain

| # | Step | Equation or table | Page |
|---|---|---|---|
| 1 | V from the site | table (7-1); 7-4-2 sends an unlisted site to the nearest listed one, and the app names the site it took | 86 |
| 2 | q = 0.5 × 10⁻³ ρ V² C_t C_s, ρ = 1.25 | Eq. (7-4) | 85 |
| 3 | C_t from the ground | table (7-2) | 87 |
| 4 | k from z and the exposure | table (7-3) | 88 |
| 5 | C_e and C_i | figure (7-2a), tables (7-4) and (7-5) | 90–92 |
| 6 | P_e = C_e k q · P_i = C_i k q | Eqs. (7-1), (7-2) | 83 |

The total force is **F = C_f k q A** (Eq. 7-3, p. 85), and a part with two faces
takes **the algebraic sum** of the two faces (7-1-3, p. 81).

**Worked example.** Cairo, V = 33 m/s, C_t = C_s = 1.00:
q = 0.5 × 10⁻³ × 1.25 × 33² = **0.680625 kN/m²**, which the chapter prints as
0.68. Marsa Matrouh at 42 gives **1.1025**, printed as 1.10.

## 2. The sign rule — the one that decides a facade

p. 84: **a positive P_i acts outward**, a negative one inward. So on a surface
with two faces:

**net = (C_e − C_i) k q**

| | C_e | C_i = +0.70 | net |
|---|---|---|---|
| Windward | +0.80 | +0.70 outward | **0.10 inward** |
| Leeward | −0.50 | +0.70 outward | **1.20 outward** |

Adding C_i to C_e instead gives 1.50 and 0.20, which is a different design on a
whole facade. The card prints both faces.

## 3. The tables

**Table (7-1), V.** 42: Marsa Matrouh, El Dabaa, El Zafarana · 39: El Salloum,
Ras Sedr, Ain Sokhna · 36: Aswan, Assiut, Hurghada, Abu Sweir, Alexandria, the
coastal areas · 33: **Cairo**, Dakhla, Siwa, Luxor · 30: Minya, Fayoum, Tanta,
El Tahrir, Damanhour, Mansoura.

**Table (7-2), C_t.** Flat, slope ≤ 5 % over a 1 km radius: 1.00 · 5–10 %: 1.20 ·
10–15 %: 1.40 · 15–20 %: 1.60 · over 20 %: 1.80 · **mountain slopes and
plateaus: 1.00** · **peaks and cliff tops: 1.80**. A slope is 1.00 and a peak
1.80, so the question is which of the two the site is on.

**Table (7-3), k.** z₀: A 0.05, B 0.30, C 1.00.

| z (m) | A open | B suburban | C city centre |
|---|---|---|---|
| 0–10 | 1.00 | 1.00 | 1.00 |
| 10–20 | 1.15 | 1.00 | 1.00 |
| 20–30 | 1.40 | 1.00 | 1.00 |
| 30–50 | 1.60 | 1.05 | 1.00 |
| 50–80 | 1.85 | 1.30 | 1.00 |
| 80–120 | 2.10 | 1.50 | 1.15 |
| 120–160 | 2.30 | 1.70 | 1.35 |
| 160–240 | 2.50 | 1.85 | 1.55 |

The open exposure is the highest and the city centre the lowest. k is a band
lookup, never interpolated. **Above 240 m the code prints no k and the page
stops.** A height exactly on a band boundary reads the **higher band**, which
the code does not print and the app declares: 30 m in exposure B reads 1.05.

**Figure (7-2a), C_e.** Windward +0.80 · leeward −0.50 · **sides −0.70** ·
**roof −0.80**. The roof is the largest suction on the building and the figure
draws it rather than tabulating it. A side face at −0.50 under-reads by 28 %.

**Figure (7-3b), a pitched roof.** C_e against tan α: −0.80 up to 0.40, a
straight transition to +0.80 between 0.40 and 0.80, +0.80 above. The two breaks
are 21.8° and 38.7°. The transition is a reading of a drawn line and says so.
**The load is taken once as suction and once as pressure** and the design is on
the worse. Figure (7-3a): the **leeward slope is a constant −0.50** and only
the windward slope goes to (7-3b) — checked at 900 dpi.

**Figures (7-4) and (7-5).** A roof that **rises away from the wind** reads
(7-3b). A roof that **falls away from the wind** is **−0.80, a constant, and
the slope does not enter** — checked at 900 dpi. The same angle gives two
different coefficients because the direction the roof runs decides, not the
angle.

**Figure (7-6), several bays.** The first bay is the only one that varies; every
bay after it is **−0.50** in all three cases, and −0.80 in the first bay of the
down case.

**Tables (7-4) and (7-5), C_i — two tables, not one.**

| Openings mostly on | (7-4) ordinary | (7-5) several bays |
|---|---|---|
| Windward | +0.70 | +0.80 |
| Leeward | −0.50 | −0.30 |
| The two sides | −0.70 | −0.30 |
| All four | **±0.30** | **±0.30** |
| Windward and leeward | −0.20 | **no such case** |

±0.30 is computed both ways and the design takes the worse. The −0.20 case does
not exist in (7-5) and is **refused** on a several-bay roof rather than applied.
Openings include doors, not windows only.

## 4. The four heights k is read at

| Case | z | Clause |
|---|---|---|
| External pressure | the height of the point | 7-5-4 |
| Internal, separated storeys | the mean level of the storey | 7-5-5-a |
| Internal, otherwise | **z = Σ(z_j A_j) / ΣA_j**, weighted by opening area | Eq. (7-5) |
| Total force | the height of the point | 7-5-6 |

One coefficient for the whole building is wrong four ways.

## 5. C_s — an input, not a computation

The annex prints **1.00** for three classes: under 60 m, a lattice tower, and a
building under four times its least plan dimension. The equation (a-1) is for
everything else, and **this app does not implement it**.

Reason: Eq. (a-5a) is printed with the exponent **0.67** (verified at 900 dpi on
p. 106), and the standard form of that spectrum carries **5/3**. On an 80 m,
12 m-wide concrete building the printed exponent gives **C_s = 2.12** and 5/3
gives about **1.03**. One of the two is wrong, the print says 0.67, and a number
that cannot be defended is not computed and then hedged in a note — it is not
computed. The engineer enters C_s; the page prints it as entered, and raises
anything under 1.00 to 1.00 in the annex's own words, because the coefficient
adds to the pressure or matches it and never reduces it.

**Open question:** is the printed 0.67 a typo in the code or a different
spectrum the code intended? Until it is settled from another source, the chain
stays out.

## 6. The gates

A gate either stops the number from existing or changes which number exists. It
is never a warning beside a number.

| Condition | Table | What a failure does |
|---|---|---|
| **d√q > 1/6** (d m, q kN/m²) | (7-7) chimney perimeter | **stops** — the table is not valid |
| **d√q > 1/6** | (7-11) lattice frame | **selects the lower column** and the work continues, up to 33 % lower |
| h/d > 25 | (7-6), (7-7) | stops — no printed value |
| rise/span > 0.6 | (7-8) | stops — the table ends at 0.6 |
| e between 0.50 and 0.70 | (7-11) | stops — **no row at 0.60 is printed** |
| e not on a printed row | (7-10) | stops — the tower curve is a lookup, not a line |
| d/h under 1 | (7-7) fence | stops |
| slope over 30° | (7-9) canopy | stops |
| e = 1.00 gives C_f = 2.00 | (7-10), (7-11) | **integrity check** on all four shapes and all three columns, run before any coefficient is returned |

Interpolation is declared where it happens, and only on a monotone table: the
fence between d/h 1 and 10, the chimney between h/d 1, 7 and 25, the canopy
between 10°, 20° and 30°, and the perimeter between its 15° angles. The tower is
never interpolated, because its curve falls from 4.00 to 1.85 and rises back to
2.00: a line through its rows reads 3.00 at e = 0.5 where the page prints 2.05.

## 7. The special cases, and the one input that flips each

| Case | Clause | The input with no default | What it changes |
|---|---|---|---|
| Fence, billboard | 7-6-5 | **grounded or lifted** | 1.20 against 2.00 above d/h = 10 — 67 %, and only 4 % at d/h = 1 |
| Chimney, minaret | 7-6-6 | **section shape**; **d′ and d as numbers** | 2.00 square against 0.70 smooth circular at the same h/d; roughness moves C_f 71 % |
| Chimney internal | 7-6-6 | **working, closed, minaret** | +0.10 against −0.80 — nine times the magnitude and the opposite sign |
| Vault | 7-6-7 | **above a building or on the ground** | at rise/span 0.1, −0.90 against +0.15; opposite in sign up to 0.3 |
| Dome | 7-6-8 | the same, plus **which zone** | upper half and lower side quarters read (b), lower front (a), lower back (c) |
| Canopy | 7-6-9 | **slope**, and where it stands | C_f printed ±, both computed; the force is normal to the surface and is resolved into two components; a/d is a position, not a coefficient |
| Lattice tower | 7-6-10 | **solidity ratio**, **member area** | the reference area is the members', not the outline; a square tower also reads the diagonal with min(1 + 0.75e, 1.20) |
| Lattice frame | 7-6-11 | **solidity ratio** and **d√q** | the lower column when d√q is not over 1/6 |

Two rows of table (7-8) print a **range**, not a number: rise/span 0.2 gives
(−0.90, 0.00) and 0.3 gives (−0.30, +0.15) above a building. Both ends are
carried, the design is checked against the worse end, and the page says both.

## 8. What this page does not do

- **C_s is entered, not computed** (section 5).
- **The pressure is computed at the building height**, and at the internal
  reference height. k changes with height, so a level-by-level design reads k at
  each level; this page says which two heights it used.
- **Wind is not carried into a foundation design.** Clause 7-6-5 says in words
  that the force on a fence is taken into account there (p. 96), and this app
  has no lateral load path into a footing.
- **The special cases do not combine.** A chimney standing on a building is a
  chimney and a building, and the page does not add the two.
- **Clause 7-1 item 5 is a floor**: whatever method a design uses, its effect is
  never less than this code's load. The floor is on the total effect.

## 9. Refusals

Every input is null until it is entered, and a missing one is refused by name
rather than defaulted: the method, the basic wind speed, the topography, the
exposure, the height, the plan dimensions, the wind direction, the openings, the
roof shape, C_s, the internal reference height. Each refusal carries its clause
and page, why the code does not settle it, and what it stops. Nothing under a
refusal is computed, and the screen and the report print the refusals in the
same words, where the numbers would have been.
