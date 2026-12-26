
## The fifteen `layout_*` masters, 26 December 2026

Re-recorded from a clean run of `layout_screen_golden_test.dart` (all thirteen
tests pass). The change is one, and it is chrome:

- `c108d5c8` - the reports page, the flag in every sheet, and the doors: every
  sheet header gained the `?` and the flag.
- `7979b06b` - the assistant: the door beside the field, and a guard that the
  chrome carries both: every field label gained the ⓘ that opens the assistant.

The diff is 0.7-0.9% of the picture, and that number is not a measure of the
change: the icons are small. Read as pixels it looks like noise; read as the
screen it is a header and a field row that did not exist when the master was
taken. A master is dated against the commit that changed the face, never
against the size of its diff.

One note for the design, not a defect: an ⓘ beside every field is a lot of
ink. It is deliberate - an engineering assistant inside the app - but a door
beside every line is a door people learn to ignore.

## The model sheet, the combined footing shots and one refusal, 26 December 2026

Eight masters, re-recorded from clean runs of their own files:

- `model_after_transfer` and its three variants - the plan sheet gained PLAN,
  DRAWN and DRAW THE PLAN in `fb1327b7` ("Plan: a drawing sheet that behaves
  like CAD"), and the shell came with it. The numbers are identical on both
  sides: 4 / 4.5 / 5 / 3.1, 500 / 250 / 140, 12.00 x 18.00 m.
- `combined_inputs_360`, `combined_no_values_360`, `combined_values_360` - the
  footing diagram, the shared-footing guide and the seismic warning banner, plus
  the shell. `combined_values_360` carries the same figures on both sides:
  0.999, 11550 x 2000, 3000 kN, 2500 mm, 23.08 m2, 11538 mm, 462 kN, 3462 kN.
- `x_footings_refusal` - a refusal master. The refusal is the screen and it is
  in both pictures; what moved is the shell and the NOT VERIFIED line becoming a
  bordered banner. The name says refusal, so the refusal stays.

## Two masters that were photographs of a leftover project, 26 December 2026

`building_screen` and `home_premium` were fresh and red: the master was newer
than the last change to the screen, so nothing about the screen had moved. What
moved was the state the test ran on. Both tests pumped their screen with no
project behind it, and were green only while the run before them had left one.

The tests now create what they photograph:

- `building screen` enters the design inputs and the footings, so the model has
  the pads it is drawn on. Without them the building stood on nothing.
- `home premium` creates the project the screen names, with a fixed date
  (created 2026-12-18, last edited 2026-12-20) - the picture said "Last edited
  2026-12-26" and would have failed again tomorrow.

Both recorded after the fix, and both pictures checked by eye before recording:
the pads are under the columns, and the card reads CURRENT PROJECT design.
