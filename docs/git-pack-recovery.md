# When git says a pack is not a pack

Twice in this repository a clone has failed mid-write with:

    error: file .git/objects/pack/pack-<hash>.pack is not a GIT packfile

while `git fsck` reports nothing wrong (at most a dangling commit), and every
read that needs an object from that pack - `git bundle create`, `git log --all`,
`git format-patch` - fails. The repository is fine; one pack file was written
while another process was reading the object store, and the file on disk is a
partial.

The fix is one command, in the clone that is failing:

    git repack -a -d

It rewrites every object into a fresh pack from the loose objects and the packs
that are intact, and deletes the broken one. After it, the same `git bundle
create` that failed succeeds.

`git fsck` is not the check to trust here: it reads the object graph, not the
pack index the failed command is opening.

If `git repack` itself fails on the same file, the clone is past saving - make a
fresh clone of the branch and re-apply the work as a bundle or a patch. Do not
delete the pack by hand: a pack that is still referenced takes its objects with
it.
