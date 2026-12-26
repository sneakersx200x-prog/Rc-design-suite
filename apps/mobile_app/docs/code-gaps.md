# Gaps found in the engine, with the numbers that found them

Each entry is a case that ran, the numbers it produced, and what is missing. An
entry here is a defect in the engine or in the code's coverage, not a note about
the screens.

## 1. The column ring is never held to the code's maximum steel

**Found:** 23 Dec 2026, while drawing the interaction diagram.

**The case:** column C5-G1 of the open project, its section typed down to
250 × 500 mm with the demand it already carries (Pu 2935.7 kN → pd 3794.3 kN).

**What the engine produced:** a ring of **48 Φ16**, which is **7.72% of the gross
section** (4825 mm² of steel in 125 000 mm² of concrete), an axial capacity of
3797.6 kN, and a row that reads **INSIDE** at a utilisation of 1.00.

**What is missing:** the ceiling is in the engine's own config as one flat
number — `ColumnsConfig.muMax = 0.04` — and nothing applies it to the ring the
engine produces. `muMin` is applied (the minimum reinforcement is enforced),
`muMax` is not. So the engine will design a section that cannot be built and
call it inside.

**And the flat number is wrong for two of the three positions.** ECP 203,
cl. 6-4-7-b, p.6-55 (PDF p. 246) sets it by position: **4% interior, 5% edge,
6% corner** of the concrete section, and never more than **8% at a lap splice**.
`ColumnsConfig.muMax` is 4% for every column, so an edge or corner column is
being held to the interior ceiling.

**Why it matters:** 7.72% is over the ceiling the code puts on a column, so the
section is not buildable, and the row's PASS is a PASS for a section nobody can
cast.

**What the charts room does about it meanwhile:** a ring over the ceiling is
reported as `OUTSIDE — steel 7.72% over the 4% interior-column maximum
(cl. 6-4-7-b, p.6-55)`, whatever the interaction curve says. The curve is drawn
from the steel, so the curve cannot see this; the limit is checked beside it,
and it follows the row's own position.

**Still open:** the engine's own row verdict does not apply the ceiling at all,
and `ColumnsConfig.muMax` still carries one number for all three positions.
Until that is fixed the row can print INSIDE for a section nobody can cast.

**Where the limit lives now:** the values and the citation are in
`SteelLimit` (`lib/column_interaction.dart`), read from the row's `ColumnType`.
The engine's `muMax` is still 4% flat.

## 2. The redistribution ceiling is described but never computed

**Found:** 26 Dec 2026, chasing why a beam sheet printed one moment twice.

**The case:** the beam line on the demo set, its moments after the ten percent.

**What the engine produced:** `redistributeMoments` applies the sheet's **10 %** to
every interior support, moves half the drop into each span beside it, and leaves
the end supports alone. `beam_patterns.envelopeBeam` passes `requested = 0.10`
and `permitted = 0.10`, both by default.

**What is missing:** the code allows up to **20 %** where its quality
requirements are met (p.4-7), and this app never computes the section's own
ceiling. `permittedRedistribution` has **no caller anywhere in the tree** — the
only parameter of that shape that does not — so `cappedBySection` is false on
every run the app makes, and the comment that promised a ceiling from the
section's reinforcement ratio was describing something that does not happen. It
now says so instead: the ten percent is a conservative choice inside the twenty,
and `beam_guide.dart` records that the clause has not been read at its heading.

**Why it matters:** the design is safe — 10 % is inside the 20 % the paper
allows — but the app cannot tell an engineer whose section would allow more that
it is leaving redistribution on the table, and a reader of the code was told a
check existed that does not.

**Still open:** read p.4-7 at its heading, take the ceiling it sets by
reinforcement ratio, and pass it as `permittedRedistribution`. Until then the
seam is documented as never firing rather than left looking like a guard.
