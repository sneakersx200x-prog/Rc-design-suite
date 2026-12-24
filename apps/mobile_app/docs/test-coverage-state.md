# How much of the app has actually been run

Last counted: 24 December 2026, on `fix/ribbed-grid` at `ac4017c`, base
`56deb239`.

**411 test files exist. 37 were executed in the last pass. 374 have never been
run in this round.**

That number belongs next to any sentence that says "tests green". A green run
over 9% of the suite is a green run over 9% of the suite, and the files that were
run are the ones this round touched: the footing, pile cap, slab and ribbed
engines with their screens, sheets and drawings.

Two kinds of file sit in the 374:

- **Files this round never touched.** Most of them. Nothing suggests they are
  broken; nobody has looked.
- **Golden tests.** The widget goldens fail on this tree at identical pixel
  counts on the base commit (43.93%, 7.90% and 40.79% on the footing renders,
  measured on `56deb239` in a clean worktree), so they are red for an
  environment reason and not a code one, and regenerating them here would bake
  this machine's font rendering into the repo.

The full suite does not finish inside one command window on this machine: it was
cut off at 115 seconds when tried whole. Running it to completion is itself a
task, and until it is done this file is the honest count.

Also missing rather than failing: `walls_screen_test.dart` and
`stairs_screen_test.dart` did not exist until 24 December 2026. Two screens that
print computed numbers had nothing checking them at all.
