# Rules for anyone editing this app

## Look at the path before you write a file

This tree is not empty ground. The workbook generator wrote tables here, and the
name you would choose for a new table is often the name of one already there.
Before creating a file, list the path and read what is in it.

Done once, wrongly: `lib/slab_two_way_tables.dart` was overwritten with the
ECP 6-2-a/6-2-b tables because the name looked free. It held the workbook's
plate-coefficient table (`kTwoWayCoefficients`, `kTwoWayRatios`) that
`lib/slab_two_way.dart` compiles against. It was caught by a compile failure in
an unrelated file and restored with `git checkout`. The new tables live in
`lib/slab_ribbed_two_way_tables.dart`.

## A check that cannot fail is worse than no check

A guard that always passes is a lie; a test that always fails is noise nobody
reads. Both hide the thing they claim to watch. Fix the check itself first.

Golden tests are the current case: their font loader looks for MaterialIcons in
`/tmp/flutter` and `/tmp/tc`, while the font is committed at
`test/fixtures/fonts/MaterialIcons-Regular.otf`. They fail before they measure a
pixel. Fix one file by hand, prove it passes and reports pixels, commit that as
the model, then do the rest one at a time. Never a regex across thirty files.
