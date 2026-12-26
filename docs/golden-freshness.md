# Is a golden master older than the screen it draws?

The re-cut itself is [golden-recut.md](golden-recut.md): one pass, cut by the
runner, on a tree that has the frame work merged. This file is the other half,
the check that says when a master needs to go back into that pass.

## Why it exists

On 26 Dec, on `ui/shell-build37`, the tree held 513 golden masters and **every
one of them was recorded before the last change to `lib/`**. `modules_dark.png`
was recorded 25 Dec 12:15 (`d9da10c6`); `lib/design/modules_page.dart` changed
25 Dec 21:55 (`d7311c53`), nine hours later.

Nothing failed. A stale master is not red in a way anyone reads as "old": it is
green against a screen nobody has, and red against the one that ships, and the
red gets filed as "the suite is unstable". On the pristine branch, with no local
change at all, `zz_modules_shot_test.dart` alone failed **6 of 6** comparisons
and four golden files run together failed **34 of 35**.

The renderer was not the problem. Three consecutive runs of one golden file gave
identical bytes; two files in one command gave the same bytes as each run alone;
`tool/test_state.py` reports 734 test files with every shared object reset.

So the check reads git dates instead of pixels.

## The check

    cd apps/mobile_app
    python3 tool/golden_freshness.py            # exit 1 when a master is stale
    python3 tool/golden_freshness.py --list     # every master and its date
    python3 tool/golden_freshness.py --tests    # the files to re-record, and how

For every golden a test records, it compares the master's last commit against
the last commit of every file under `lib/` the test can reach through its
imports, and names both dates and both files:

    test/goldens/agg_chooser.png
        master 2026-12-25 18:31:40 +0200
        lib/aggregate_engine.dart changed 2026-12-25 19:45:29 +0200

`--tests` turns the verdict into the worklist: one line per test file, most
stale first, with the command that records it. 68 files, 167 masters on the
tree above, about 45 minutes at 40 seconds a file.

It runs in `analyze.yml` beside the shared-state check. That job's checkout is
`fetch-depth: 0`, and the tool refuses to answer on a shallow clone rather than
answer wrongly: a shallow clone has one date for every file, so every master
would compare fresh.

## Numbers, and which tree they describe

The figures above were measured on `ui/shell-build37` on 26 Dec, before the
Arabic type work. `train-preview-ci39` is 263 commits ahead of that branch and
does not contain it, so its masters, its file set and its count are its own:
re-run `--tests` there before quoting a number.

Blunt count on that branch: 513 of 513 masters older than the newest `lib`
change. The check's count is the precise one - 167 of 504 - because it follows
what each test actually draws through.
