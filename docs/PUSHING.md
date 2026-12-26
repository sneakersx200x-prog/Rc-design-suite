# Pushing to this repository from an agent sandbox

The sandbox has network access to `https://github.com/sneakersx200x-prog/Rc-design-suite.git`
for fetch and `ls-remote`, but no credential: `git push` fails with
`could not read Username for 'https://github.com'`. There is no token in the
environment, no credential helper and no `~/.git-credentials`.

The token lives in the user's vault as the login **`GitHub token - Rc-design-suite`**.
Copy it into a private file and let git read it through `GIT_ASKPASS`, so the
value never appears in a command line, a log or a message:

```bash
tools vault write-file --name "GitHub token - Rc-design-suite" \
  --key password --return-channel app_chat --json      # returns {path: ...}
TOK=/home/sandbox/.vault/github-token-rc-design-suite-*/password
printf '#!/bin/sh\ncat %s\n' "$TOK" > /tmp/askpass.sh && chmod 700 /tmp/askpass.sh
GIT_ASKPASS=/tmp/askpass.sh GIT_TERMINAL_PROMPT=0 \
  git push https://x-access-token@github.com/sneakersx200x-prog/Rc-design-suite.git \
  HEAD:refs/heads/<branch>
rm -f /tmp/askpass.sh "$TOK"      # the token file is single-use: delete it
```

Never print the file, never paste the token into a message, and delete both the
askpass script and the copied file when the push is done. Push a new branch
rather than force-pushing an existing one: a branch name is cheaper than
somebody else's commits.

## The object store: checked, and clean

A clone that carries the whole history is the only one that can answer "is this
object corrupt", and the answer has to be written down, not assumed. On
2026-12-26 02:36 (Africa/Cairo), `git fsck --full` on the working clone
returned **no corrupt and no missing objects**, and `git fsck --full
--no-dangling` returned nothing either, so nothing reachable from `train` is
damaged. What it did print were `dangling` commits, blobs and trees - the
normal residue of rebases and `git am` sessions, not damage.

If a later clone says `fatal: loose object ... is corrupt` or `not a GIT
packfile`, run these two before believing it:

```bash
git fsck --full                 # corrupt or missing objects, anywhere
git fsck --full --no-dangling   # the same, for what train can reach
```

If anything reachable is damaged, re-clone from `origin` rather than repairing
in place, then confirm the new clone's head and that `git fsck --full` prints
no `corrupt` and no `missing` line.
