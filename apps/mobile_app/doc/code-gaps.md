# Code gaps that change a number

Each line is something the print says and the engine does not do, or does
differently. None of these are label fixes: each one moves a design number.

## Biaxial column, clause ٦-٤٦ (ص. ٦-٥٣) - open

The equivalent moment is computed with the coefficient bα from جدول ٦-١٢-ب,
which runs 0.90 to 1.75 over five R_b rows (0 to 0.4) and four moment ratios
(0, 0.33, 0.5, 1); the ratio taken is the smaller of the two moments'. The app
uses معادلة ٦-٤٤ with β alone, and bα exceeds 1 in most of the table, so the
app's equivalent moment is smaller than the print requires. That is
unconservative, not extra.

To do: establish what the biaxial path in column_engine.dart actually computes
(whether bα exists at all, and whether it reads the table or a constant), then
implement ٦-٤٦ with bα from جدول ٦-١٢-ب. If bα is absent it changes the design
number of every biaxial column: report the before and after on one card before
generalising.

## Minimum steel, clause ٤-٢-١-٢-٤ item ج - open

1. μ_min itself is 0.225 √(f_cu / f_y) with the root over f_cu alone. The
   engine matches this.
2. Where the computed ratio is below μ_min, the print takes the computed ratio
   plus 0.30 percent, capped at μ_min. The engine applies neither.
3. The percentage minimum (0.25 percent mild, 0.15 or 0.18 percent deformed,
   straight line between) is on the actual concrete section area A_c, not b·d.
   The engine uses b·d, so a T-section's minimum is on the wrong area.

## Stirrup bend in column links - open

Beam links carry the hook bend (a quarter turn of radius (D + φ)/2, so a φ10
link gains 110 mm developed); column links take the engine's stirrup length,
which has no bend. The same φ10 link is cut two different lengths depending on
the element. The bend belongs in the stirrup length for every element.

## Bond length against جدول ٤-٩ - open

The module returns less than the table: 952.6 against 960 at fcu 20, 777.8
against 800 at fcu 30, up to 2.8 percent below. Unconservative wherever it is
used, which is every bar in the schedules. The table is the code; the engine
matches it or it is wrong.

## Beam straining actions at a bar end - open

The app exposes only the line's largest sagging and hogging moments and its
shear at the column face. Eq 4-69 needs M_u and Q_u at the section where each
bar actually ends, so the beam schedule rows cannot be checked against it.
ContinuousBeamResult.spanResults and supportMoments need to be exposed to the
beam design consumer.
