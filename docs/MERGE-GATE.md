# Getting a branch into build/app

`build/app` is the integration branch. Nothing lands on it without passing the
same gate, and the gate runs on your own branch first so you are the one who
sees the failure.

1. Work on your own branch. Commit as usual.
2. Push it: `git push origin <your-branch>`. The Analyze workflow runs on it
   (format, analyze, tests; golden tests are excluded).
3. Read the log. If format or analyze fails, fix it and push again. The run for
   your previous push is cancelled automatically, so push freely.
4. When the run is green, rebase onto the integration branch:
   `git rebase --onto origin/build/app $(git merge-base origin/build/app HEAD) <your-branch>`
5. Resolve conflicts, then run the gate locally if you have Flutter, and push
   the rebased branch. Wait for green again.
6. Make the bundle:
   `git bundle create <name>.bundle origin/build/app..HEAD`
7. Send the bundle with the last run number and its result.

Rules that are not negotiable:

- The app is called ASTRUCT. `grep -rin monsha lib/ test/ android/` returns
  nothing.
- The gate is format, analyze, tests. A warning fails the analyze step, so
  remove it rather than ignore it.
- If a conflict is about behaviour rather than spelling, stop and say so. A
  guessed resolution that compiles is worse than a branch that waits.
- Never edit a golden to make a test pass. Ask first.

## When an agent sends a second bundle from the same branch

Do not rebase the whole bundle onto the integration branch. The earlier
commits are already merged, so every one of them conflicts with itself and you
spend an hour resolving work that is already in.

    git log --oneline <the tip you already merged>..<the new head>

Cherry-pick only those commits. In practice a second bundle is one or two new
commits on top of work that landed, and the cherry-pick applies with no
conflicts at all.

The same rule for files: take the author's own files from their branch, and
every other file from the integration branch. A rebase that reports zero
conflicts can still carry a hundred files the author never touched, and those
files put other people's work back by a day.

## A finder on a lazily built list must prove the list built

A widget list builds as it scrolls. `find.text('x')` on a row that is below the
viewport returns nothing, and nothing is exactly what an assertion of absence
expects, so the test stays green while the row it was written to guard is
mounted a hundred pixels out of reach.

The difference between "the row is not there" and "the row has not been built
yet" is not visible in the finder's result. So:

- Scroll to the thing by its own text with `scrollUntilVisible` before
  asserting it is there, and before asserting it is not.
- Never write `findsNothing` or `findsNWidgets(0)` against a list without first
  proving the list reached the place that absence is claimed about.
- A test that passed the first time it was written, on a screen nobody has
  scrolled, is a suspect, not a success.
