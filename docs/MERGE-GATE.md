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
- **A gate that does not run the suite is not a gate.** On 25 Dec 2026 the
  eighteen static checks were all zero on a tree that carried 47 red tests, and
  two builds went out before anyone saw it: the checks read the source and never
  ran `flutter test`. The suite is now a gate line (`tool/known_reds.py`), and
  the only reds allowed are the ones in `tool/known_reds.tsv`, each with the
  reason it is red and the todo that owns it. That list only shrinks: a line
  whose test passes fails the gate until somebody deletes it. A red with no
  owning todo is not a known red, it is a defect being shipped, and it belongs
  in the release notes.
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

## "The commit is not on any branch" is usually a stale fetch

`git branch -a --contains <sha>` only searches the branches you have, locally
and as remote-tracking refs. A commit pushed to a branch this clone never
fetched, or fetched before the push, comes back from that command with nothing
at all - which reads as "the fix was lost", and sends whoever asked looking for
a bug that does not exist. On 26 Dec 2026 exactly that happened: `98deb384` (the
bottom bar's five equal items) was reported as being on no branch, because the
clone had `origin/train-preview-ci39` from before the push.

    git fetch origin <branch>
    git log --oneline FETCH_HEAD --grep="<the commit's subject>"

Fetch first, then say it is missing. And when the answer matters to somebody
else, say which command gave it: "not an ancestor of my HEAD" is a fact about
your clone, not about the branch.
