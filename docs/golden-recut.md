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

The one that was not stale: `column_tie_block_ar_light.png`, which differs by a
single pixel of height — a line that wraps or does not, in the Arabic block.
Measured in one pump, block and picture were both 760, so nothing is cropped;
the pixel is a real layout difference and it wants eyes, not a re-cut.
