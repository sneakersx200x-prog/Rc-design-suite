# Guards on values that were never computed

A sweep of `lib/` for the shape that has bitten this app four times:

```dart
minimum > 0 && value >= minimum
```

It looks like a guard and reads as a verdict. When `minimum` is zero because the
print carries no row - or because nobody entered it - the expression returns
`false` and the page paints a failure, or a pass, for a comparison nobody made.

**The rule:** a condition on a value that was not computed is a MISSING CHECK.
The states are within, below, and nothing to compare. The third is PARTIAL with
its reason, never a fail, and never a pass.

The rule lives in `apps/mobile_app/lib/design/element_status.dart`, where the
app's status vocabulary lives.

## The filters used, in the order they were tried

```
1 (too narrow, superseded)
   (> 0 | >= 0 | != 0) &&        on a line that also carries
                                 bool | Ok | ok | passes | valid | applies

2 (wide)
   (> 0 | >= 0 | != 0) &&        or        && x (> 0 | >= 0)

3 (the one the counts below come from)
   >\s*0(?![.\d])      >=\s*0(?![.\d])      !=\s*0(?![.\d])      !=\s*null\s*&&[^&]*>\s*0
```

Counts over `lib/` with filter 3: **455 / 96 / 41 / 83**. These are occurrences,
not lines. Another sweep on the same tree reported 77 / 164 / 21 / 285 for what
it called the same four shapes - the definitions differ (it counts lines and
includes `> 0)` inside strings). **A count without its filter means nothing.**

## What was found

### Verdicts on a value that was not computed

| site | what it did | state |
|---|---|---|
| `lib/cover_inputs.dart` `slabThicknessOk` | `minimum > 0 && thickness >= minimum`; a period with no table row read as "the slab is below its minimum" | **fixed**: `slabThicknessState` (within / below / notComputed) |
| `lib/bar_schedule.dart:45` `lapLengthM` | with the two steel areas not entered, `underTwice` was false and the lap was computed **without** the 1.3 factor: a lap 30% shorter than the clause asks, printed as though it were right | **fixed**: the unknown takes 1.3 (the longer), and `lapStaggeredOnUnknownAreas` lets a caller say so on the row |
| `lib/wind_gates.dart:166` `chimneyHdGate` | `hd <= top && hd > 0`; `hd` not entered read as "the gate failed" | **fixed**: `notComputed` on the gate and a code of its own, painted as a missing check |
| `lib/stair_engine.dart:426` `thicknessPasses` | `minThicknessMm > 0 && designThicknessMm >= minThicknessMm` | **not mine**: the stair owner fixed it in bundle `d0087851`; check that the fix is the three-state one |

### Everything else the sweep found, by kind

- **Presence checks** - the app holds a value or it does not, and no verdict is
  painted from the answer: `bar_schedule.dart:371,505`, `bar_schedules.dart`
  (19 sites: `x > 0 ? x : fallback`, `if (x > 0) row`), `design/bar_layer.dart:18`,
  `stair_engine.dart:182`, `stirrup_detail.dart:321`, `torsion_input.dart:41`,
  `footing_screen.dart:459`, `slabs_screen.dart:239,373`, the
  `design/*_drawings.dart` sites (a bar is drawn only when it has a count and a
  diameter).
- **Search and section selection** - deciding to try another depth or diameter,
  not issuing a verdict: `beam_design.dart:324,333,473,576,605,631,708,709,717`.
- **Input guards** - refusing to compute at all: `slab_engine.dart:441`,
  `walls_engine.dart:863`, `geotech_engine.dart` (nine sites), `building_model`,
  `frame3d`, `frame_solver`.
- **Geometric conditions on values that were computed**: `footing_engine.dart:528,530`,
  `walls_engine.dart:381`, `geotech_engine.dart:819,820,1071`, `seismic_engine`,
  `continuous_beam`, `layout_engine`, `load_chain.dart:881`.
- **Drawing and UI**: `design/slab_drawings.dart` (nine), `plan_editor`,
  `update/apk_download`, `assistant_search`.

## The general rule that came out of it

**The unknown takes the longer or the heavier, never the shorter, and it says it
is unknown.** A short number that looks computed is worse than a long one that
says why.
