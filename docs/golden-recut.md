# The golden re-cut

One job, one pass, once. Everything below assumes the same rule: **the frames are
cut by the runner (`.github/workflows/record-goldens.yml`), in Arabic, on a tree
that has the frame work merged, and nobody runs `--update-goldens` on a laptop.**

## Why it is one pass and not 396 decisions

396 of the 477 masters in `test/goldens` disagree with what the screens draw on
a clean `train`. A sample of them, opened side by side, is the same story every
time: the content is identical and the chrome moved — a header row, a bottom
bar, an icon row, a new tab, and the palette with it. The masters predate the
screens growing their chrome, and the proofread moved the citations to Latin
digits.

A frame that differs only by chrome is not 396 defects. It is one re-cut.

## What the re-cut must be run with

- `setLanguage('ar')` in the harness — the language the engineer reads. The
  frames that were nearly matching (0.12%, 1.46%) exploded to 11.38% and 18.56%
  when the language came in, which proves the masters were cut by a harness that
  never set it.
- `goldenSurface()` for the surface, the pixel ratio, the platform and the text
  scale, taken per test and released with it (`test/golden_surface.dart`).
- The seven static Manrope faces, not the variable file.

## What is not a re-cut

- **A test that fails before it reaches its golden.** Fix the state the screen
  reads — language, theme, sheet scope, project. `docs/testing.md` has the four
  cases.
- **A master for a screen that no longer exists.** Those are deletions; a re-cut
  would make a picture of nothing permanent.
- **An ordinary assertion test whose numbers moved.** `load_chain_test`,
  `load_chain_tree_test`, `family_verdict_test`,
  `design_screens_read_the_project_test` and `screens_from_home_test` record no
  golden at all — `matchesGoldenFile` does not appear in them. They need their
  expectations updated, and a re-cut cannot do it.

## The one untagged golden in the load-chain set

`footing_haunch_render_test` records `x_footings_refusal.png` and carries **no
`@Tags(['golden'])`**, so `--exclude-tags "golden,live"` does not exclude it: it
runs on every CI run and it will go red the moment the footing seeding lands.
That one is not a quiet rot; it is a build that stops.

### The two ribbed frames, re-cut because the screen was rebuilt

`x_ribbed_design.png` and `x_ribbed_caveats_open.png` failed at 100% and were
re-cut on purpose. What changed, master against render, opened side by side
first: the header gained the help, frame and menu buttons and the OPEN chip
became a filled badge with a dot; the tab row gained CHECKS AND TESTS; the foot
gained the app bar (Home, Modules, Projects, Tools, Settings); and the content
lost the room those took, so it sits higher and the last rows fall below the
fold. Nothing in the numbers moved: Table 6-2-a, centre to centre 5400 mm,
alpha 0.653, beta 0.177, M short 29.5, M long 15.4, steel in the rib 209 mm2,
support state continuous, top steel 100 mm2, bottom bars 2 x 12, and all six
caveats word for word.

The provenance says the same thing the pixels do: both masters were cut in
`3b04f8ba` at 20:28 on 24 Dec, and the chrome that moved them landed on 25 Dec
- `81dba082` at 13:49 (the bar at the foot of every screen) and `d4fb1e11` at
20:42 (the CHECKS AND TESTS tab). The screen was rebuilt under the picture.

Both frames are still cut in English, because the test sets no language. They
will move again in the Arabic pass, and that is expected.

## Frames examined one by one, with the verdict

Each of these was opened as a pair — master on the left, what the screen draws
today on the right — before anything was decided about it.

| frame | what moved | verdict |
| --- | --- | --- |
| `all_dark_aggregate.png` and the rest of the `all_*` family | header icon row, the bottom bar, and the proofread's Latin citations; every figure identical | stale master, screen right |
| `shot_slab_plan.png` | the bars' colour only, from `SheetPalette.dark.brand`; the schedule identical (`98 × B2 · 69 × B4`, `B2 Ø10@125`, `t = 140 · c = 20`) | stale master — **and it was hiding a real improvement: the centre bars were nearly invisible on the dark ground and are now readable** |
| `x_footings_refusal.png` | the header and the bottom bar, plus the `CHECKS AND TESTS` tab | stale master |
| `influence_hall_frame.png` | the icon row and the bottom bar | stale master |
| `set_button.png` | palette and chrome; the status line changed on purpose in `701caa78` | stale master, and the test needed its palette pinned |

`column_tie_block_ar_light.png` was first written down here as a one-pixel
curiosity. That was wrong, and this is the measurement that corrects it: re-run
on the same tree, the master is 759 and the render 760, but 54750 pixels differ
- 22.5% of the frame. `column_tie_block_en_dark` differs by 17.2% and
`tie_detail_drawing` by 13.6%.

What moved is the Arabic paragraph, not the drawing's numbers: every figure is
identical (71.1 kg, rows 81 and 82, 1.78 m, 64.4 and 26.7 kg, 135 degrees,
b - 2c = 400, h - 2c = 400). The line pitch in the render is smaller, so more
lines fit, everything below drifts up by up to 12 px, and the block ends 1 px
lower than the master.

The provenance is in the dates: these masters were cut in 2ba90c35 at 00:02 on
25 Dec, and 72a102de - the Arabic fallback in lib - landed at 12:19 the same
day. The master was recorded twelve hours before the face the screen draws with
today. So this frame belongs in the re-cut, and the note has to say that its
Arabic paragraph changed size because of the fallback, not because the screen
moved.

### The three hall frame masters, cut with a project behind them

`influence_hall_frame.png` was a picture of a refusal: the tab said *The
detail needs fcu and fy from the project* and drew nothing else. It is a state
the app shows an engineer who has not set the grades, not the screen the tab
is for, so the master was wrong rather than early. All three are cut now, with
the grades, the loads and the footing inputs entered.

- **`influence_hall_frame.png`** - no soil data, two-hinged, level: the
  pickers, the span and height, the depth table (51.41 kN/m on the beam,
  1238 mm column, 1548 mm beam), the connection, and the analysis
  (-1427.94 kN m connection moment, 237.99 kN thrust, -514.12 kN vertical,
  total load 1028.24 kN, Sigma V = 1028.24).
- **`influence_hall_frame_weak.png`** - weak (clay), three-hinged, sloping,
  apex 3.00 m, sloping span 20.88 m: the depths move to 1670 and 2088 mm and
  the screen adds its note that the member is designed for M and N together.
  **The analysis block prints the same six figures as the two-hinged frame**
  (-1427.94, 237.99, -514.12, 11442.66, 1028.24). Three hinges should not
  leave the beam moment where two did. Recorded as drawn, and flagged: this
  wants the engine's owner, not a re-cut.
- **`influence_hall_frame_monolithic.png`** - a fixed base, ordinary frame,
  no soil data: the numbers do move (-1498.78 connection moment, 372.18
  thrust, -743.28 base moment, 1000.82 crown), the screen warns that a fixed
  base against no soil data goes against the lecture's pick, and the whole
  connection page follows underneath.

### The three levels masters, cut in batch one

- **`levels_list.png`** - `Top of footing` moves `+11.229` to `+11.015` and its
  note moves `bottom of footing + 0.714` to `+ 0.500`. The cause is known and
  is the harness, not the screen: the test now enters `enterFootingInputs`
  (q 250 kN/m2, founding depth 1.500 m, fcu 30, fy 400), so the footing is
  500 mm thick where the old master was cut on a 714 mm one. Every other level
  is identical.
- **`levels_section.png`** - the same change, drawn: the section's `Top of
  footing +11.229` becomes `+11.015` with the same footing thickness. Roof
  +27.515, Floor 4 +24.415, Floor 3 +21.315, Floor 2 +18.215, Floor 1 +15.115,
  GL +11.605 and `Bottom of footing +10.515` are unchanged.
- **`levels_survey.png`** - the numbers were identical before the cut; what
  changed is that the test now returns to the top of the tab before the
  capture. The old replacement was taken mid-scroll and cut the first card in
  half, so the master is now the tab as a reader opens it: BM1, the mark's
  level 12.500, backsight 1.420, the two readings 2.315 and 1.905, founding
  depth 1.500, and the flat site.

### Batch two: the slab tabs

- **`slab_tab_materials.png`** - cut. The numbers are identical (fcu 30 MPa,
  fy 400 MPa, fire period 2 h, slab type 1, aggregate 2); what changed is the
  header, the filled REVIEW chip and the bar at the foot.
- **`slab_tab_results.png`** - cut, for the same reason and no other: effective
  depth 115.0, d1 105.0, As,min 210.0, required cover 25 mm, durability "not
  read", cover verdict REVIEW - every figure unchanged.
- **`slab_tab_geometry.png`** - **not cut.** The screen now designs on the
  effective span and the numbers move with it: L_eff 4.725 m is new, the
  thickness check goes 140 vs 135 to 140 vs 128 mm, the moments 16.6/12.1 to
  15.2/10.7, the steel 437/346 to 397/306 mm2/m, and the verdict OK to
  PARTIAL - deflection not computed. Five figures and a verdict; the
  deflection check is now reported as not run, which is a question for the
  slab's owner and not a re-cut.

### Batch three: the free truss

- **`influence_truss_free.png`** and **`influence_truss_free_mechanism.png`** -
  cut. Opened both pairs before cutting: every joint, every member, every
  figure and every word is identical - M1 0.00, M4 0.00, M6 -8.33, M10 10.00,
  M9 -8.33, M11 6.67, M2 6.67, largest compression -8.33 kN, largest tension
  10.00 kN, RC and RA 5.00 kN, and in the mechanism frame the same
  m + r - 2j = 8 + 3 - 12 = -1 with "No numbers". What moved is the header,
  the bar at the foot, and the slider thumbs' colour.

### Not cut: the building frame

`influence_building_frame.png` is a different matter and stays parked. The
master is in Arabic and the render is in English, and the numbers moved with
it: largest moment 2891.93 kN m to 1204.97 kN m, Sigma V -82.40 to -35.88,
M2 0.742 to 0.716, and the whole internal-forces table differs line by line
(-30.77 / -15.10 / -478.70 against -13.52 / -6.65 / -202.05 at the first row).
A master in one language cannot be compared with a render in another, and a
moment that halves is a question for the frame's owner.

### `influence_hall_frame_weak.png`, cut again after the engine fix

The master this batch cut first recorded a defect: a sloping three-hinged
frame was solved by the indeterminate solver, which has pin bases and no crown
hinge, so it printed a two-hinged frame's numbers under the three-hinged name.
`81d69fca` closes it - both cases go through the closed form, H = wL^2 /
(8(h + rise)), and the crown moment is zero by definition.

Cut again on that engine, and the two hinges are where they should be:
**crown moment 0.00 kN m, base moment 0.00 kN m**. The connection moment is
1713.73 kN m, the thrust 285.62 kN, the vertical at the base 514.12 kN, the
total load 1028.24 kN with Sigma V equal to it, and the internal-forces table
carries 1713.73 / 285.62 / 514.12 on every member.

The thrust is 285.62 and not the 324.44 the fix was described with, and the
reason is the load, not the formula: this frame carries 51.41 kN/m, and
51.41 x 20^2 / (8 x (6 + 3)) = 285.6. The 324.44 belongs to the 58.4 kN/m
frame in the fix's own test.

### `footings_from_model.png`, parked: the load came back and it is not the master's

The master was a picture of rows designed on nothing. `startProjectIfNone` seeds
the footings at the moment the project opens, and every fixture enters the loads
after that, so `FootingsProject.fromModel` read a chain with no loads in it: Pu
0.0 on every column, every pad at the 0.50 m minimum, under a note that reads
like a design. The soil was already entered in the fixture - it was never the
soil that was missing.

Re-seeded on the chain after the loads (`enterFootingsFromModel` in
`test/app_frame.dart`), and twice, because the load a column carries includes
its own weight, which is its length, which is the footing's thickness, which is
the design the soil gives. One pass comes back light.

Pu is back, and it is not the number the master holds:

| row | master | render |
| --- | --- | --- |
| C1 corner | Pu 429.891406 kN, 1.20 x 1.25 m, t 714 | Pu 1186.33890 kN, 1.95 x 1.95 m, t 500 |
| C2 edge | Pu 1166.25468 kN, 1.95 x 1.95 m, t 714 | Pu 2104.96718 kN, 2.60 x 2.60 m, t 500 |

Parked, and not cut, for two reasons.

1. Every number moved, and the load is the one that matters: the chain now
   gives C1 237.27 kN a floor where the master was recorded on 85.98. That is
   the same 18.5 m^2 the chain's own sub-line implies for a corner column on a
   15 x 12 m grid - a question the chain owner already holds - and a footing
   sized on it is 2.60 m square. Cutting this master would freeze a load nobody
   has explained.
2. The render clips it. `1186.33890` is drawn wider than the Pu field and the
   last digits are cut off at the field's edge, so the picture does not even
   print the number it computed. A field that clips a load is a defect in the
   screen, and it is the screen's to fix before this master is recorded.

The thickness is 500 and not 714 on both rows, which is cl. 6-7-1 (p.6-69) and
not the 40 phi dowel rule the master was recorded on.

## `goldens_test`: the nine masters that were stale, and the two that were wrong

Cut on 26 Dec 2026, each one opened against its render before it was written.
The old home, the old header and the old wording are what these nine were
holding; the numbers on them did not move.

| master | what changed |
| --- | --- |
| `home_screen_full` / `home_screen_default` | the home before the dashboard: "No project yet / Create a project" against the project's own quantities (RC 40.8 m^3, steel 1830 kg, cement 83.1 t, sand 232 m^3, 12 checks computed / 12 pass). |
| `home_premium` | the same home again, against the modules dashboard: 33 modules, 0 verified. |
| `building_screen` | a header with a back arrow and a breadcrumb where there was a bare title; the picture, the angles and every control are the same. |
| `panel_table_full` | wording only: "wu = 12.853 kN/m^2, carried from Loads!C34" is now "the project's own design load". 12.853, 5.0 m and 32.13 kN m/m are unchanged. |
| `projects_tab_list` | the list is ordered by last saved, so Villa B is above Tower A, and the two dates are today's. |
| `projects_tab_saved` | chrome and the foot nav; every line of the page is the same. |
| `splash_vector_photo` / `splash_vector_pure` | the plate. The master was the wireframe building on the old blue plate; the splash draws the three photographic plates now. |

Two more were not stale masters but **wrong** ones: `column_screen_phone` and
`footing_screen_phone` held a picture of the **home screen**, because the tap
that was meant to reach the module did not reach it when they were recorded. A
master of the wrong screen is not a master with a pixel difference, and cutting
it as one would have frozen the wrong picture. Both were photographed again as
the screen they name.

The splash pair was also a fixture defect, not a screen defect: the test called
`precacheImage` before the first `pumpWidget` - which throws `Bad state: No
element` and leaves the picture undecoded - and it decoded `mark.png` and
`hero.jpg`, the old assets, while the rotator shows three webp plates. Pumping
first and decoding `HeroPlates.all` draws the screen. A golden that is one
colour now fails on its own, before it is compared: see
`test/flutter_test_config.dart`.
