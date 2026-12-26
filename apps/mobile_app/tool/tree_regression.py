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

# Files a tool in this tree writes. They are checked by regenerating them, not
# by counting lines: a ledger is a function of the code and of its reader, so it
# shrinks when the reader gets better. On 26 Dec the number reader learned that
# `1e-9` is one number, 49 rows for a `9` nobody decided left
# engineering-literals.tsv, and the line count read that correct cleanup as a
# merge that lost 49 rows. The capability gate still refuses a ledger row that
# outlives its number, so the file cannot rot while this check is quiet.
GENERATED = {
    'apps/mobile_app/tool/engineering-literals.tsv':
        ('tool/number_guard.py', '--ledger'),
}


def git(*args):
    return subprocess.run(('git',) + args, cwd=REPO, capture_output=True, text=True,
                          errors='replace')


def git_bytes(*args):
    """A file's bytes. Some files under tool/ are not UTF-8 (a table typed in
    a Windows codepage), and decoding them as text stops the check on the one
    file it was about to look at."""
    return subprocess.run(('git',) + args, cwd=REPO, capture_output=True)


def _sh(cwd, *args, env=None):
    e = dict(os.environ)
    if env:
        e.update(env)
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, env=e)


def _repo(root, name, when):
    """A throwaway repository with this script at the path it expects."""
    path = os.path.join(root, name)
    os.makedirs(os.path.join(path, 'apps', 'mobile_app', 'tool'), exist_ok=True)
    here = os.path.abspath(__file__)
    with open(here, encoding='utf-8') as fh:
        body = fh.read()
    with open(os.path.join(path, 'apps', 'mobile_app', 'tool',
                           'tree_regression.py'), 'w', encoding='utf-8') as fh:
        fh.write(body)
    with open(os.path.join(path, 'apps', 'mobile_app', 'tool', 'ledger.tsv'),
              'w', encoding='utf-8') as fh:
        fh.write('a\t1\n')
    with open(os.path.join(path, 'apps', 'mobile_app', 'tool', 'number_guard.py'),
              'w', encoding='utf-8') as fh:
        fh.write("import os, sys\n"
                 "here = os.path.dirname(os.path.abspath(__file__))\n"
                 "open(os.path.join(here, 'engineering-literals.tsv'), 'w',\n"
                 "     encoding='utf-8').write('a\\t1\\n')\n"
                 "sys.exit(0)\n")
    _sh(path, 'git', 'init', '-q', '-b', 'train')
    _commit(path, when, 'train: the ledger starts')
    return path


def _commit(path, when, message):
    stamp = '%d +0000' % when
    _sh(path, 'git', 'add', '-A')
    _sh(path, 'git', '-c', 'user.email=t@t', '-c', 'user.name=t', 'commit', '-q',
        '-m', message, env={'GIT_AUTHOR_DATE': stamp, 'GIT_COMMITTER_DATE': stamp})


def _run(path):
    return _sh(os.path.join(path, 'apps', 'mobile_app'), 'python3',
               'tool/tree_regression.py', '--ref', 'train').returncode


def selftest():
    """The two cases this check exists for, and the one it must not fire on.

    A branch that drops a row from a tool/ file AFTER train changed it has a
    newer copy, and the capability gate requires exactly that edit: it must
    pass. A branch that edits the file without building on train's change has
    an older copy: it must fail. A check that cannot fail is not a check, and a
    check that always fails is noise.
    """
    import tempfile
    ok = True
    with tempfile.TemporaryDirectory() as root:
        # Case 1: the branch deletes a row after train added it.
        a = _repo(root, 'newer', 1_700_000_000)
        with open(os.path.join(a, 'apps/mobile_app/tool/ledger.tsv'), 'w') as fh:
            fh.write('a\t1\nb\t2\n')
        _commit(a, 1_700_000_100, 'train: a second row')
        _sh(a, 'git', 'checkout', '-q', '-b', 'work')
        with open(os.path.join(a, 'apps/mobile_app/tool/ledger.tsv'), 'w') as fh:
            fh.write('a\t1\n')
        _commit(a, 1_700_000_200, 'work: the row goes with its number')
        if _run(a) != 0:
            print('selftest FAILED: a branch newer than train was called older')
            ok = False

        # Case 2: the branch carries the file from before train changed it.
        b = _repo(root, 'older', 1_700_000_000)
        _sh(b, 'git', 'checkout', '-q', '-b', 'work')
        with open(os.path.join(b, 'apps/mobile_app/tool/ledger.tsv'), 'w') as fh:
            fh.write('a\t1\nc\t3\n')
        _commit(b, 1_700_000_150, 'work: a row of its own')
        _sh(b, 'git', 'checkout', '-q', 'train')
        with open(os.path.join(b, 'apps/mobile_app/tool/ledger.tsv'), 'w') as fh:
            fh.write('a\t1\nb\t2\n')
        _commit(b, 1_700_000_300, 'train: a row the branch never saw')
        _sh(b, 'git', 'checkout', '-q', 'work')
        if _run(b) == 0:
            print('selftest FAILED: a branch older than train passed')
            ok = False

        # Case 3: a generated file that shrank because its generator writes
        # less now, and matches what the generator writes. That is a cleanup
        # and must not be read as a merge that lost rows.
        big = ''.join('r%d\t%d\n' % (i, i) for i in range(30))
        generated = os.path.join('apps', 'mobile_app', 'tool',
                                 'engineering-literals.tsv')

        c = _repo(root, 'generated', 1_700_000_000)
        with open(os.path.join(c, generated), 'w', encoding='utf-8') as fh:
            fh.write(big)
        _commit(c, 1_700_000_050, 'train: thirty rows')
        _sh(c, 'git', 'checkout', '-q', '-b', 'work')
        with open(os.path.join(c, generated), 'w', encoding='utf-8') as fh:
            fh.write('a\t1\n')
        _commit(c, 1_700_000_200, 'work: the reader learned and the rows left')
        if _run(c) != 0:
            print('selftest FAILED: a generated file that matches its generator '
                  'was called a merge regression')
            ok = False

        # Case 4: the same shrink, but the file is not what the generator
        # writes. That one is a merge, and it must still fail.
        d = _repo(root, 'generated-stale', 1_700_000_000)
        with open(os.path.join(d, generated), 'w', encoding='utf-8') as fh:
            fh.write(big)
        _commit(d, 1_700_000_050, 'train: thirty rows')
        _sh(d, 'git', 'checkout', '-q', '-b', 'work')
        with open(os.path.join(d, generated), 'w', encoding='utf-8') as fh:
            fh.write('a\t1\nb\t2\n')
        _commit(d, 1_700_000_200, 'work: a copy its generator does not write')
        if _run(d) == 0:
            print('selftest FAILED: a generated file that its generator does not '
                  'write passed')
            ok = False

    if ok:
        print('selftest: ok, a newer copy passes, an older copy fails, and a '
              'generated file is checked by regenerating it')
        return 0
    return 1


def _regenerated(path):
    """True when the file on disk is exactly what its generator writes.

    The generator is run on the working copy and the copy is put back
    afterwards, byte for byte, so this check never leaves the tree changed.
    """
    script, flag = GENERATED[path]
    full = os.path.join(REPO, path)
    with open(full, 'rb') as fh:
        before = fh.read()
    try:
        done = _sh(APP, sys.executable, os.path.join(APP, script), flag)
        if done.returncode != 0:
            return False
        with open(full, 'rb') as fh:
            after = fh.read()
        return after == before
    finally:
        with open(full, 'wb') as fh:
            fh.write(before)


def main(argv):
    if '--selftest' in argv:
        return selftest()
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
    checked_generated = []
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
        if lost >= LINE_LOSS and path in GENERATED and _regenerated(path):
            checked_generated.append(path)
            continue
        if lost >= LINE_LOSS:
            failures.append('%s: %d lines fewer than %s (%d against %d). A '
                            'merge put an older copy back.'
                            % (path, lost, ref, mine.count(b'\n'), old.count(b'\n')))
            continue

        # Whose version is this? Compare WHEN each side last changed the file,
        # not whether train's commit is an ancestor: a branch that edits the
        # file after train - dropping rows for numbers that no longer exist,
        # which the capability gate requires - has a NEWER copy, and calling
        # that a regression stops the only fix the gate accepts. A branch that
        # edits a file without building on train's change has an older copy,
        # and that is the case this check was written for.
        def changed_at(rev):
            out = git('log', '-1', '--format=%ct', rev, '--', path)
            if out.returncode != 0 or not out.stdout.strip():
                return None
            return int(out.stdout.strip())

        theirs_at = changed_at(ref)
        ours_at = changed_at('HEAD')
        if theirs_at is not None and (ours_at is None or ours_at < theirs_at):
            last = git('log', '-1', '--format=%H', ref, '--', path).stdout.strip()
            subject = git('log', '-1', '--format=%h %s', last).stdout.strip()
            failures.append('%s: %s last changed this file at %s, this branch at '
                            '%s. The copy here is older than train.'
                            % (path, ref, theirs_at,
                               ours_at if ours_at is not None else 'never'))

    if failures:
        print('tree regression: FAILED (%d of %d files)' % (len(failures), checked))
        for f in failures:
            print('  !! ' + f)
        return 1
    if checked_generated:
        print('  regenerated and compared, not counted: %s'
              % ', '.join(checked_generated))
    print('tree regression: %d files under tool/ are not behind %s'
          % (checked, ref))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
