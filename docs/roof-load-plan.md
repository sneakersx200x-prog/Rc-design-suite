# The roof's own load, and the three places a load is chosen

Branch `roof-own-load`, cut from `18c8f90d`. No code yet: this file is the
plan and the acceptance numbers, so the change starts from a measured target
instead of a direction.

## The defect

`loads_engine.dart:186` computes the roof's factored load:
1.40 x 5.90 + 1.60 x 2.00 = **11.460 kN/m2** (`Loads!C33`).

`load_model.dart:169` computes one `factoredKnm2`:
1.40 x 6.895 + 1.60 x 2.00 = **12.853 kN/m2** (`Loads!C32`).

`building_model.dart:373` returns that one number as `designLoadKnm2`, and
every element in the building is designed on it. `beam_loads.dart` does not
contain the word roof, and `frame3_for_model.dart` gives every level the same
line load: `totalLoad += w * span * (levels - 1)`.

So the roof is designed on **+12.16%** of its own load. On this project the
roof is lighter than the floor (no partitions, finishes 2.0 against 1.995), so
the error is over-design: a 5.00 m roof beam comes out at As+ 543 mm2 where its
own load gives 489 mm2, +11.0%. A roof whose dead load is heavier than the
floor's - insulation, screed to falls, water tanks - reverses the sign, and
then the roof is under-designed.

## What has to change, in order

1. **`LoadModel` carries the roof.** `LoadModel.of` (`load_model.dart:43`)
   already receives `LoadsInputs`, which holds `roofFinishes`, `plaster` and
   `extra`. The roof's dead load is `slabSelf + roofFinishes + plaster +
   extra`, the same composition `loads_engine.dart:182` uses, and the roof's
   live load is `i.roofLive`. Add `roofDeadKnm2`, `roofLiveKnm2` and
   `factoredRoofKnm2` beside the existing three, null while an input is
   missing, exactly as `factoredKnm2` is. No default, no zero.

2. **A line is designed for the worse of its two loads.** One section serves
   every storey of a line, so the section is the one the worse storey needs.
   `designBeamLineWithLoads` designs twice - the floor load and the roof load -
   and returns the heavier section, with both results kept so the card can say
   which governed. This is the half that fixes the beam.

3. **The frame puts each load on its own level.** `frame3_for_model.dart:205`
   computes `deadPart`/`livePart` from one `design.frameLoadKNm` and
   `:249` applies it to `levels - 1` storeys. The top level takes the roof
   line load and the rest take the floor's. Without this, step 2 is safe only
   while the roof is the lighter of the two: the frame would still compute the
   roof's moments on the floor load, and a heavy roof would be under-designed
   in the member that carries it.

4. **The screens say which load they are showing.** `load_chain.dart:705`,
   `building_screen.dart:97`, `frame_loads_screen.dart:219` and
   `plan_screen.dart:350` read `designLoadKnm2` and print one number per
   building. A roof load that exists and is never printed is the same defect
   as a column with no analysis.

## Acceptance, by hand

Reference loads, one 5.00 m span, 250 mm wide, fcu 30, fy 400, no wall:

| | wu kN/m2 | line load kN/m | wL2/8 kNm | depth mm | As+ mm2 |
|---|---|---|---|---|---|
| roof on its own load | 11.460 | 21.81 | 68.16 | 450 | 489 |
| roof on the floor load (today) | 12.853 | 24.13 | 75.42 | 450 | 543 |
| floor, unchanged | 12.853 | 24.13 | 75.42 | 450 | 543 |

The floor's design must not move by a single digit: this branch changes the
roof, and a floor beam that changes means the load reached it by a path nobody
intended.

The test: a model with `referenceLoadsInputs()` where the roof's dead load is
set *heavier* than the floor's (a screed to falls), asserting the beam is
designed on the roof's number and not the floor's - the direction that
under-designs is the one the test has to pin, because the light-roof direction
fails safe and will not be noticed.

## What is not in this branch

The load combinations: `1.40 D + 1.60 L` stays the only combination here, and
the lateral cases keep the factor they have. Three separate branches, and this
is the first.
