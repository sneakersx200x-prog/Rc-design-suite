# Incidents in the repository itself, and what fixed them

Not code defects: things that happened to the repo or to the machine that a
later reader would otherwise have to work out from scratch.

## 1. A full disk truncated an object, and the check that passed it

**When:** 24 Dec 2026, overnight, on a workspace at its 1 GB budget.

**What was seen:** a `git fetch` wrote a pack that ended
`error: file .git/objects/pack/... is not a GIT packfile`, and later a rebase
died on a loose object:

    error: inflate: data stream error (unknown compression method)
    fatal: loose object 8bb5c3769e10661636a47a63c10ff050ffb5d5fc is corrupt

The object was **52 bytes**: it was being written when the disk filled, so it
was truncated, not absent.

**What made it hard:** `git fsck --connectivity-only` reported the repository
clean. It walks the graph and confirms that everything referenced exists; a
half-written object that is present and referenced passes it. The object only
showed up when a full `git fsck` read its contents.

**What fixed it:**

1. Free space first - `apps/mobile_app/build` was 214 MB and `du` on the whole
   workspace timed out, so the build directory is the thing to delete first.
2. Delete the corrupt object, then find who references it:
   `git fsck` names the parent tree, and `git log --all --format='%H %T'` shows
   whether any branch still points at it.
3. Here nothing did: the only reference was a **stash from before a compaction**
   whose content had already been applied. `git stash drop`, then
   `git reflog expire --expire=now --all` and `git prune` removed the last
   references, and a full `git fsck` came back silent.

**What is in place now:** `tool/preflight.sh --deep` runs a full `git fsck`,
reading every object. It takes about half a minute on this repository, which is
right after an interrupted operation or once a week, and too slow on every push.

**The lesson worth keeping:** `--connectivity-only` answers "is everything
here?", not "is everything here readable?". A disk that fills truncates whatever
was being written at that moment, so one truncation means the next operation's
writes are suspect too - check the objects, not the graph.
