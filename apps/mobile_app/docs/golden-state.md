# The goldens that are red, and why each one is red

A golden is a photograph of a screen. When one fails, exactly one of two things
is true: the screen changed on purpose and the photograph is stale, or the
screen changed by accident and the photograph is right. This file records which
one, per golden, so that a red run means something to the next reader instead of
being a number everybody learns to scroll past.

Rule: a golden is re-recorded only after someone has looked at the new image and
said what changed on it. A re-record without that is a suite that has been
taught to agree.

Measured on `steel-max` at `79e0e66a` unless a line says otherwise. CI runs
`flutter test --exclude-tags golden`, so none of these gate a merge; they are
the standing debt the golden re-cut works through.

## The slab screen renders, three of them

| golden | test | pixels | why |
|---|---|---|---|
| `goldens/zz_slab_light.png` | `zz_slab_render_test` `slab light` | 26.48 %, 190646 px | stale photograph: the master shows a designed panel with numbers, the screen now opens on a project with no materials and says so |
| `goldens/zz_slab_dark.png` | `zz_slab_render_test` `slab dark` | 26.48 %, 190624 px | same, dark theme |
| `goldens/zz_slab_ar.png` | `zz_slab_render_test` `slab arabic` | 22.44 %, 161594 px | same, Arabic; the master was recorded in English |

All three were already red at `0c159b20`, the commit this branch was built on:
stashing the branch's changes and running `test/zz_slab_render_test.dart` alone
fails the same three at the same counts. They are base-state drift, not this
branch's doing.

## The wall screens, four

| golden | why |
|---|---|
| `goldens/walls_add_button.png` | the add button's row moved when the guide row became one line |
| `goldens/zz_walls_guide_ar_light.png` | same move, Arabic |
| `goldens/zz_walls_walls_ar_light.png` | same move, Arabic |
| `goldens/zz_walls_guide-empty_ar_light.png` | same move, Arabic, empty guide |

Named in `d2e5e531` and red since before `d2153203`.

## The theme pairs and the release render

| golden | pixels | why |
|---|---|---|
| `goldens/theme-home.png`, `theme-analysis.png` (`zz_theme_pairs_test`) | 2.78 % and 2.53 %, both themes | recorded before the home page's icons and colours changed |
| `goldens/v1110-home.png` (`zz_release_render_test`, "home carries the version") | 2.80 % | the version string on the home page moved |

Recorded earlier on this branch; counts unchanged since.

## The footings guide page: 16.22 %, cause found and narrowed but not yet named

Measured on `drawings-bars` (off `8a8d0011`): `x_footing_guide_top.png` **16.22 %,
560399 px** and `x_cap_guide_top.png` **0.78 %, 26988 px**. Both images were looked
at: the content is identical - same thirteen steps, same Arabic, same badges,
same clause lines, same equation - and **every card is a few pixels taller**, so
the shift accumulates down the page. The shorter page drifts less because the
same per-card shift covers a smaller fraction of it.

What has been ruled out, by measurement rather than by argument:

- **the card code**: `lib/guide_steps.dart` is byte-identical (`4054ac41…`) on
  `train` and in the guide author's tree, and the committed golden is
  byte-identical too (`d1b6a575…`);
- **the fonts**: `test/flutter_test_config.dart` already runs `loadAppFonts()`
  before every test file, so Manrope, NotoSansArabic, MaterialIcons and
  NotoSansMath are loaded everywhere. Adding a second `FontLoader` to
  `guide_render_test` changed the diff by **zero pixels**;
- **the environment**: the page recorded at `9f657c6b`, the commit that recorded
  the golden, in this worktree on this SDK, comes out **byte-identical** to the
  committed picture (`cmp` clean).

So the drift arrived with **a commit between `9f657c6b` and `8a8d0011`** - an
886-commit range. The bisect is scripted, not walked:

```
git bisect start 8a8d0011 9f657c6b -- apps/mobile_app
git bisect run flutter test test/guide_render_test.dart
```

with a wrapper that maps "failed to load" (a commit that does not compile) to
`git bisect skip` and a real pixel failure to `bad`. First candidates to read:
anything touching `guide_steps.dart`, `design/tokens.dart`,
`design/sheet_scaffold.dart` or `test/app_frame.dart` in that range - a top bar
or a strip that gains a row shifts every card below it by a constant, which is
the shape of this drift.
