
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
