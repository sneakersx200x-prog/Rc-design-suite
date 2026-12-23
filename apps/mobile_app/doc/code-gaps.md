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
