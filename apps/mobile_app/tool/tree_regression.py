#!/usr/bin/env python3
"""No file under tool/ may be older than the copy on origin/train.

A merge brought `tool/citecheck.py` and `tool/gen_pending_clauses.py` back 87
lines, and the citation register then reported 61 citations that were not
there. Nothing in the suite failed: the checkers are not the app, and a checker
that lost half its body still runs and still answers. The only thing that would
have caught it is comparing the file with the branch it was merged from.

So, for every tracked file under a `tool/` or `tools/` directory:

  1. it is a failure when our copy has twenty lines or more fewer than
     origin/train's copy. A checker losing a fifth of itself in a merge is the
     shape of the loss this exists for; a one-line edit is not.
  2. it is a failure when the commit that last touched origin/train's copy is
     not in this branch's history. That is the case a line count cannot see:
     the file came back to an older version wholesale, and it may even be
     longer than train's if the old version had more lines.
  3. a file train does not have is new work and passes. A file we deleted is a
     failure - a checker cannot leave the tree by accident and stay quiet.

Usage, from apps/mobile_app:
  python3 tool/tree_regression.py            check against origin/train
  python3 tool/tree_regression.py --ref X    check against another ref
"""

import os
import subprocess
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(os.path.dirname(APP))
LINE_LOSS = 20


def git(*args):
    return subprocess.run(('git',) + args, cwd=REPO, capture_output=True, text=True,
                          errors='replace')


def git_bytes(*args):
    """A file's bytes. Some files under tool/ are not UTF-8 (a table typed in
    a Windows codepage), and decoding them as text stops the check on the one
    file it was about to look at."""
    return subprocess.run(('git',) + args, cwd=REPO, capture_output=True)


def main(argv):
    ref = 'origin/train'
    if '--ref' in argv:
        ref = argv[argv.index('--ref') + 1]

    if git('rev-parse', '--verify', '--quiet', ref).returncode != 0:
        # Try once to bring it in, so a fresh clone is not a red gate.
        git('fetch', '--no-tags', 'origin',
            '+refs/heads/%s:refs/remotes/%s' % (ref.split('/')[-1], ref))
    if git('rev-parse', '--verify', '--quiet', ref).returncode != 0:
        print('tree regression: FAILED - %s is not in this clone, so nothing '
              'was compared. Run: git fetch origin train' % ref)
        return 1

    listed = git('ls-tree', '-r', '--name-only', ref)
    if listed.returncode != 0:
        print('tree regression: FAILED - could not list %s: %s'
              % (ref, listed.stderr.strip()))
        return 1
    train = set(listed.stdout.splitlines())

    ours = git('ls-files')
    if ours.returncode != 0:
        print('tree regression: FAILED - could not list the tree: %s'
              % ours.stderr.strip())
        return 1

    watched = [p for p in ours.stdout.splitlines()
               if '/tool/' in '/' + p or p.startswith('tool/')
               or '/tools/' in '/' + p or p.startswith('tools/')]

    failures = []
    checked = 0
    for path in watched:
        if path not in train:
            continue  # new work: train has never seen it
        if not os.path.exists(os.path.join(REPO, path)):
            failures.append('%s: train has it and this branch does not. A '
                            'checker does not leave the tree by accident.' % path)
            continue
        checked += 1
        with open(os.path.join(REPO, path), 'rb') as fh:
            mine = fh.read()
        theirs = git_bytes('show', '%s:%s' % (ref, path))
        if theirs.returncode != 0:
            failures.append('%s: could not read %s:%s' % (path, ref, path))
            continue
        old = theirs.stdout
        if old == mine:
            continue

        lost = old.count(b'\n') - mine.count(b'\n')
        if lost >= LINE_LOSS:
            failures.append('%s: %d lines fewer than %s (%d against %d). A '
                            'merge put an older copy back.'
                            % (path, lost, ref, mine.count(b'\n'), old.count(b'\n')))
            continue

        # Whose version is this? The commit that last touched train's copy must
        # be in our history; when it is not, our copy predates it.
        last = git('log', '-1', '--format=%H', ref, '--', path)
        if last.returncode == 0 and last.stdout.strip():
            commit = last.stdout.strip()
            if git('merge-base', '--is-ancestor', commit, 'HEAD').returncode != 0:
                subject = git('log', '-1', '--format=%h %s', commit).stdout.strip()
                failures.append('%s: %s has this file from %s, which is not in '
                                'this branch. The copy here is older than train.'
                                % (path, ref, subject))

    if failures:
        print('tree regression: FAILED (%d of %d files)' % (len(failures), checked))
        for f in failures:
            print('  !! ' + f)
        return 1
    print('tree regression: %d files under tool/ are not behind %s'
          % (checked, ref))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
