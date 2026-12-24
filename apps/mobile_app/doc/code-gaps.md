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

## Minimum steel, clause ٤-٢-١-٢-٤ item ج - implemented, three parts, one test each

1. μ_min itself is 0.225 √(f_cu / f_y) with the root over f_cu alone. The
   engine matches this.
2. Where the computed ratio is below μ_min, the print takes the computed ratio
   plus 0.30 percent, capped at μ_min. The engine applies neither.
3. The percentage minimum (0.25 percent mild, 0.15 or 0.18 percent deformed,
   straight line between) is on the actual concrete section area A_c, not b·d.
   The engine uses b·d, so a T-section's minimum is on the wrong area.

Done in lib/beam_engine.dart (beamAsMinMm2, beamMinSteelPercent,
beamConcreteAreaMm2) with test/beam_min_steel_test.dart, one test per part so a
failure names the part. What moved:

- Part 2 is not decoration and it moves the floor DOWN at the light end: a
  section with no flexural demand takes 0.30 percent of b·d (405.0 mm2 on a
  250 x 600 with d 540) instead of mu_min b·d (415.93). Above mu_min the floor
  stays the clause's, not the flexural steel.
- Part 3 moves the floor UP wherever a slab is credited: on a 250 web x 600
  with a 1200 x 150 slab, A_c is 292500 mm2, and deformed steel at f_cu 30
  gives 438.75 against the old 415.93.
- The steel decides the percentage and the beam engine had no steel input at
  all. mildSteel is a parameter now; null means nobody said, and then the mild
  0.25 percent stands in (the larger of the two) and the note says it is a
  stand-in. No caller passes it yet, so every beam is designed as mild steel
  until the sheet says which steel it is.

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

## The 3D model draws geometry he did not enter - open, next after the palette

His rule: he designs the model and sets its dimensions, and the app does not put
in a design from its own head. These are in building_3d.dart and are removals,
not polish:

1. The stair tower: BuildingPlan.tower, lines 113-118, model.widthM + 3.0, with
   its walls (wallT, line 432) and the stair (plan.stairShaft, line 155, treads
   9, going 0.28, lines 493-500).
2. The balcony: BuildingPlan.balcony, lines 142-150, model.depthM + 1.4, and
   its slab balZ 0.20.
3. The railing: the balcony block in buildBuildingBoxes, lines 356-430,
   railH 1.05 + capH 0.05.
4. The missing slab: BuildingPlan.front, lines 106-110, stops at
   xLines[length-2], so the last bay in X has no slab - 14.34 of 181.25 m2 on
   every floor.
5. The corbels: the same block, edgeW 0.20, corbH 0.25, corbD 0.45, lines
   362-374, drawn as columns, which is where four invented columns on 48 come
   from.

Constants that should be model inputs, with today's values as visible defaults:
columnSideM 0.50, beamWidthM 0.25, slabThicknessM 0.14 (building_model.dart
lines 169, 170, 198), wallT 0.20, and one storeyHeightM for every storey (line
203, heightM = floors * storeyHeightM) where he needs a height per storey.

Beam depth is computed by the design engine from its spans and loads, so it is
not a constant and does not change here; but say what the 3D draws before the
design has run.

Gate: drawn_vs_input_test.dart from the 3D agent. On a four-storey model
(4.5/6.2/3.8 and 5.1/7.4, storey 3.3) it reports 264 boxes drawn, 104 of them
from families that do not exist in his model, 12 tower walls on a model with no
walls, 4 columns on 48 that he did not place, 158 boxes outside the box he set,
and 14.34 m2 of slab missing on every floor. It goes green by removal, not by
editing the expected numbers.

## Pile cap and combined footing keep their design in memory only - open, decided

Both screens say OWN DESIGN, both read a process-wide singleton
(`PileCapProject.shared`, `CombinedFootingProject.shared`), and neither writes
to the project store: there is no 'pileCap' or 'combined' key in app_state.dart
or project_store.dart. What he types in INPUTS dies when the app closes, which
is a worse promise than a fixed input, because a fixed input shows itself at the
first touch and this one is trusted and built on.

Decided: keep both titles, move the singletons into the store the way the other
modules are stored, and let the cap and the combined footing appear on the
project row. A project saved before this reads with a visible default rather
than being rejected - the same schema rule the model already follows.

Sequencing: after the palette refactor, the 3D removals and the two theme tests.

Also worth telling him with the next build: the APK he holds predates the cap
work on this branch.

## The bill of quantities is computed, not read from his file - open, stated

The bill on the Reports page is summed by the app's own engines from the model
in the project. It does not read the steel cells out of his workbook, and no
screen prints a workbook cell as if the engine had produced it. So a bill that
matches his sheet is a parity result - the engine and his sheet agree on this
building - and it is not evidence that anything read his file. Read it the other
way round and a matching bill looks like a read, which it is not.

Two consequences worth keeping in view when the two are compared:

- His sheet prints the column steel as two lines: bars (4,102.31 kg net in
  b499o) and ties (1,513.26 kg). The app's bill prints one Columns line, and it
  is bars plus ties (5,615.58 kg net). Compare that with the two lines added,
  not with the bars line.
- His sheet's total is printed twice: net (26,985.59 kg) and after waste
  (29,144.44 kg = 29.144 t). The app carries no waste factor at all, so its
  total is a net total and may only be compared with 26,985.59. Adding a waste
  factor, and splitting bars from ties on the bill, are separate jobs for the
  app's owner - neither is a defect in a number the app prints today.

Pinned by `test/boq_cells_from_his_file_test.dart`, which reads the cells with
the app's own reader and states both pairs.

## There is no tank design, so there is no tank shop drawing - open, stated

The DXF module draws every element the app designs: column, beam, footing, pile
cap, slab, wall, stair. It draws no tank, and that is a gap in the product, not
a missing sheet.

- No branch of this repository carries a tank engine or a tank screen. The only
  tank code is `TankPainter` in `lib/painters.dart`: a decorative section with a
  water line, referenced by no screen.
- His workbook has no tank design sheet either. Its tank is an isolated
  calculator on tab 23, whose own header says it reads from and feeds nothing;
  tab 26 displays it and tab 16 draws it. `bar_schedules_screen.dart` already
  records this as `GapKind.notInEither`.
- A tank shop drawing needs a design first: wall thickness, base thickness, the
  water load, the crack control and the bar call. Drawing a section from
  dimensions alone would print a sheet with no bar call, which is the same
  failure as a wall sheet with `NO BAR CALL`.

So: no tank sheet until a tank engine exists. When one does, it arrives the way
the stair did - an engine with a test against his own case, then `lib/dxf/` reads
it.

## Coverage gap: the reads from his workbook

`test/goldens_file_test.dart` has eight tests that open his workbook
(`b498-153735a0-353aeb56.xlsx`) and print what it holds: the home capture, the
slab results, the pile cap checks and its three tabs, the column detail, the
combined footing and the footing tabs. The file is 15 MB of his own work and he
edits it daily, so it is not in the repository: a copy would be a conflict on
every edit and CI would run against a stale one.

Those tests are skipped when the file is absent, with the reason on the run:
`requires the user's workbook (not in the repo) - this path is not covered by
CI`. This is a gap in coverage, not a defect: the reads are exercised on his
machine, and nowhere else. A synthetic fixture would close it only for a test
that reads cells it already knows; these compare the screen against his numbers,
so a made-up workbook would assert a screen against made-up numbers.

## Open defect: five goldens were saved at a size the test does not ask for

`test/model_3d_camera_test.dart` fails five of its captures with `image sizes do
not match` - `model_3d_default`, `model_3d_under`, `model_3d_top`,
`model_3d_front`, `model_3d_turned`. That is not a pixel difference to weigh: the
stored PNG and the render do not have the same dimensions, so the comparison
cannot run at all. It is red on `origin/build/app` at `4174024` with the same
five names, so it predates the work on this branch and is not caused by it.

It is recorded here as an open defect, not as an acceptable difference: a golden
that cannot be compared checks nothing, and the five screens it stands for are
uncovered until the captures are re-cut at the viewport the test sets.

## Punching shear: two gaps and one clause number (Dec 24 2026)

The punching engine (`lib/punching_engine.dart`) follows 4-2-2-3 correctly:
`qa = 0.8 lambda_s (alpha d/bo + 0.2) sqrt(f_cu/gamma_c)`, `qb = 0.316 lambda_s
(0.5 + a/b)`, `qc = 0.316 lambda_s sqrt(...)`, the 1.70 cap, `lambda_s =
(1000/d)^0.25 <= 1`, alpha 4/3/2 and beta 1.15/1.30/1.50. It does not use
`q_cu = 0.16 sqrt(f_cu/gamma_c)`, which is one-way shear (4-29) and belongs to
the beams, where it already is.

Two gaps remain, both on the resistance side:

1. **gamma_c is a constant 1.5.** cl 3-16-a gives gamma_c = 1.5[(7/6) - (e/t)/3],
   not under 1.5, for compression with moment. A column carrying moment has a
   higher gamma_c and therefore a lower punching resistance than the engine
   computes. `e/t` is not an input of the punching screen.
2. **cl 4-47 is not implemented at all.** There is no punching reinforcement
   path: no `A_st`, no `q_sup`, no `0.45 sqrt(f_cu/gamma_c)` ceiling, no
   `f_y <= 350`, no links at d/4 in at least two rows, no `s <= d/2`, no 2d or
   L/6 or L_min/4 extent, and no 250 mm slab-thickness gate (p.4-26, 1-b and
   Fig 4-12) under which reinforcement is not allowed at all. A punching screen
   that cannot design links can only report the concrete alone, and today it
   does not say that either.

Also: no `rho` appears anywhere in the 203 punching equations. The engine has
none, and neither should any screen built on it.

## The band check cannot fail on area any more (Dec 24 2026)

cl 6-7-2-4 places a pile's tension steel inside 1.5 diameters of that pile's
axis. The check that used to fail on the starter cap - 17 per cent of the steel
inside a 900 mm band where a third is needed - now passes by construction,
because the bars are placed into the bands rather than spread over the cap:
`barsInBand = ceil(barsX / pilesInRow)`, so the area inside the band is always
at least its share. The area branch is therefore a fact, not a verdict, and the
card should print both numbers and stop calling it a check.

What can still fail is the band physically holding its bars: `barsInBand` bars
of `barDia` at the minimum clear spacing have to fit inside 1.5 D. That is not
checked yet.

## The slenderness exemption of 6-4-1-c is tested, not observed

`slenderExempt` is implemented and covered by
`test/column_slender_exempt_test.dart`, which drives it on a constructed
column. No row of the app's own workbook is both over the slenderness limit and
under 0.04 f_cu A_c, so the exemption changes no number in the workbook today.
It is implemented and tested, and not seen on any real project.

## Combined footing rigidity: the code's number, and the gate (Dec 24 2026)

cl 6-7-3-2-a/b, printed p.6-74: a combined footing or mat is rigid when
`K_r >= 0.500` (Eq 6-60a) **or** the mean spacing to the neighbouring columns is
under `1.75/beta` (Eq 6-60b). Otherwise it is flexible and the code says to
analyse it by soil-structure interaction.

The engine had `0.050` in place of `0.500` - a tenth - and joined the two with
`&&`. `rigid` was then read by the screen only: the linear pressure and the beam
design ran either way, so a flexible footing was designed as a rigid one with a
note beside it. Both are fixed in the engine: the constant is `krRequired`, the
join is `||`, and `review` names the clause, both numbers and the missing
analysis. A flexible footing now reports REVIEW.

Still open: the screen has to stop printing the pressure and the steel when
`review` is set, and soil-structure interaction is a future item, not a partial
one.

## Unit conversion: 1 kgf = 10 N in this code (Dec 24 2026)

Appendix 4, note م-4-2: the code prints 9.81 in the conversion table and then
says the equations in this code use 1 kgf = 10 N. So 1 kgf/cm2 = 0.1 N/mm2
exactly, and 250 kgf/cm2 is 25.0 MPa, not 24.52.

The scan of lib/ for 9.80665, 9.81, 0.0980665, 98.0665 and 0.0981 returns one
hit: 0.0981 inside a row of lib/slab_two_way_tables.dart, which is a table
coefficient, not a conversion. No engine converts a resistance or a stress with
9.81. Anything that does convert a weight, a mass or a load may keep 9.81: that
is physics, not the code.

Also from the same appendix: Eq 4-30 is printed in N/mm2 in the middle of a page
of kg/cm2 equations. A reader who takes the page's unit gets a factor of ten.
Any equation in lib/ sourced from 4-30 has to be checked for its own unit, not
its neighbours'.

## Assumptions the engines design on (Dec 24 2026)

A check that reads a value the screen never asks for is not a missing check: it
is a check made on an assumption. The distinction matters because an assumption
in the safe direction closes the question, and one in the other direction opens
a defect. Two are known today, both in the beam path:

- **Bearing width.** `beam_design.dart` passes `inp.columnWidthM * 1000`, the
  project's column width, not the column's dimension along the beam. A 300 x 600
  column carrying a beam on its 300 face is read as 500. The allowed bearing
  load is then larger than the real one, so this assumption is **not** in the
  safe direction and is the first of the two to fix.
- **Unbraced lateral length.** `beam_design.dart` takes the longest span. A beam
  braced at mid-span is designed as if it were not, which is conservative, but
  it is still an assumption a person is entitled to see.

Rule for both, and for anything found later: **a conservative assumption gets
written down; a non-conservative one gets fixed.** Both are recorded, one waits.

The list to build next, so a person can see the ground they are standing on:
bearing width, unbraced length, effective span (cl 6-3-1-2, whose rule in
lib/beam_span.dart no engine calls), ke, and any other number an engine supplies
for itself.

## The beam's bar row was counted on a flat 25 mm - implemented

cl 7-3-3-1 asks for max(bar diameter, 1.5 x the nominal maximum aggregate)
clear between neighbours; aggregate_engine.spacingRequirement already said so,
and its own comment says the clause has no flat 25 mm. The beam never called it:
barsPerRow and beamBarLayout took clearSpacingMm = 25.

Now barsPerRow takes nominalMaxAggMm and asks spacingRequirement; beamBarLayout
refuses a row with no aggregate entered, the way a beam refuses without its
steel, and bar_schedules reads the project's ('aggregate','nominalMaxMm') with
the demo stating 20 mm. What moved: a 184 mm clear width at a 20 mm aggregate
holds four O16, not five - the fifth needs 4x30 + 5x16 = 200 mm. O12 still holds
five (4x30 + 5x12 = 180), so only the rows where the aggregate, not the bar, set
the spacing changed.

## The beam's cover was a typed 25 mm, not Table 4-13 - implemented

جدول ٤-١٣ ص.٤-٧٢ sets the cover by exposure class and f_cu, 20 to 45 mm, and the
cover never below the largest bar. The beam measured its section to the steel
with the typed cover alone, so a beam in a class 3 exposure at f_cu 20 was
detailed 10 mm short of the table and nothing said so.

table413CoverMm lives in cover_inputs.dart now and the footing engine delegates
to it, so the two engines read one table. The beam takes exposureClass and uses
the largest of the typed cover, the table's, and the largest bar; a beam with no
exposure class refuses and names the table, the same shape as the steel type and
the aggregate. BeamDesignInputs.exposureClass is nullable and the line takes the
project's ('cover','exposure') with the demo stating class 1.

What moved: on the sheet's own 250 x 500 beam (f_cu 30, class 1, cover 25, bar
16) the table asks 20 and the typed 25 governs, so d is 459 as it was. At f_cu 20
and class 3 the table asks 35 and d falls from 459 to 449 on the same section.
