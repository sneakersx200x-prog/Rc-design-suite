# What the tests are allowed to hide

Written after the audit of 2026-12-24 (`golden-audit.md`, on train `188ff2da`).
The numbers in it: 583 test files, 76 skipped by the tag filter, 23 of those
carrying tests that are not pictures, and 5 files comparing goldens with no tag
at all.

CI runs `flutter test --exclude-tags "golden,live"`
(`.github/workflows/apk2.yml`, `.github/workflows/analyze.yml`). A tag is
therefore not a label. It decides whether a test runs, and a test that does not
run cannot fail, cannot be counted, and cannot tell anyone that the app is
broken.

## The rules

**1. A logical test never lives in a tagged file.**

The tag is per file, so one picture in a file silences every other test in it.
`pad_placement_test` was the proof: tagged golden, compares no pixels, and
failing with `Expected: <12> Actual: <0>` - a real defect in what the drawing
does with the footings, invisible because the file was tagged for pictures.

When a file needs both, split it: the pictures in one file with the tag, the
judgements in another with none. A test that reads a widget, a number or a
verdict is a judgement, whatever the screen looks like.

**2. A file that compares no pixels carries no golden tag.**

Three files were tagged golden and compare no golden at all: `beam_page_render`,
`zz_arabic_set`, `zz_set_pdf_sample` (`pad_placement` was the fourth until it
was fixed on 2026-12-24).

Careful with the count: a golden compare can hide behind a local helper
(`tools_shots_test.dart:42` does it, and most of the `zz_` files do), so the
check is on the file's behaviour, not on a grep of the test bodies. A file that
compares pixels through a helper still earns its tag; a file whose tests never
reach one has no reason for it.

**3. A file that compares pixels carries the tag.**

Five files compared goldens with no tag, so CI ran them and they failed for a
reason that is not the code's: `footing_haunch_render`, `layout_transfer`,
`refusal_page_render`, `ribbed_screen`, `site_plan_shot`.

Pixels depend on the host's font rasteriser, which is why the tag exists; the
repo already says so in `codemagic.yaml`. A pixel test that runs on a machine
that did not record it is a red build that says nothing about the app.

**4. The failing number is a count of what runs, not of what is broken.**

"95 failing" counted the tests CI executed. Behind the filter sat 23 files with
judgements in them, and at least one of those was failing for real. Before that
number is quoted to anyone, say which of it is pixels and which is logic: a
pixel failure cannot be fixed off the recording machine, and a logic failure
counted as pixels is a defect nobody is looking at.

## The check

    cd apps/mobile_app
    grep -l "@Tags(\['golden'\])\|@Tags(\['live'\])" test/*_test.dart | wc -l
    grep -l "matchesGoldenFile(" test/*_test.dart | wc -l

The two lists are not meant to be equal - a file may hold both kinds - but a
file in the second list and not the first is rule 3 broken, and a file in the
first whose tests never reach `matchesGoldenFile` is rule 2 broken.

## When the compiler exits unexpectedly, look at the memory

`flutter test` printing `The Dart compiler exited unexpectedly` while
`flutter analyze` is clean is not a code defect: the front-end compiler was
killed. This box has 2 GB, and a `flutter_tester` left behind by an earlier run
holds enough of it that the next compile dies. Measured on 26 Dec: one stale
`flutter_tester` at 12 % of memory, `free` at zero, `stair_pdf_thickness_test`
failing to load; killed it, 1.4 GB free, the same file green 3/3 with no code
change.

So: before calling a test red, check `free -m` and `ps aux --sort=-%mem`, and
clear a stale `flutter_tester`. A test that never compiled is not a result.

Do not write `pkill -f flutter_tester` in the same command as the test run: the
pattern matches the shell's own command line and kills the run.
