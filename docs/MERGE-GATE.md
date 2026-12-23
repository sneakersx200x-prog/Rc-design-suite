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
