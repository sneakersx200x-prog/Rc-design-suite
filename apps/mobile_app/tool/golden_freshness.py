#!/usr/bin/env python3
"""A golden master that is older than the screen it draws is not a test.

Why this exists: on 26 Dec the tree held 513 golden masters and every one of
them was recorded before the last change to lib/. `modules_dark.png` was last
recorded at 12:15 on the 25th and `modules_page.dart` changed at 21:55 the same
day, nine hours later. Nothing failed, because a stale master is not red - it is
green against a screen that no longer exists, and red against the one that does.
Then someone runs the suite, sees 34 of 35 comparisons red, and concludes the
suite is unstable. It is not unstable. It is old.

What it checks: for every golden a test records, the last commit that touched
the master, against the last commit that touched any file under lib/ that the
test can reach through its imports. A master older than a file it draws is
stale, and the failure names both dates and both files.

Usage, from apps/mobile_app:

  python3 tool/golden_freshness.py            # check, exit 1 when stale
  python3 tool/golden_freshness.py --list     # print every master and its date
  python3 tool/golden_freshness.py --tests    # the files to re-record, and the
                                              # command that records each one

The environment matters and is part of the record: goldens are recorded and
compared on Linux with Flutter 3.50.3, which is what CI runs. A master recorded
on another platform will not compare here, however fresh it is.
"""

import os
import re
import subprocess
import sys

GOLDEN_CALL = re.compile(r"matchesGoldenFile\(\s*'([^']+)'")
ASTUCT_IMPORT = re.compile(r"import 'package:astruct/([^']+)'")
RELATIVE_IMPORT = re.compile(r"import '([^':]+\.dart)'")


def git_dates(paths):
    """The last commit date of each path, from one git log walk.

    git prints names relative to the repository root, and this runs from the
    app's own folder, so the prefix is taken off here: without it every lookup
    misses and every master looks fresh, which is the one answer this check
    must never give by accident.
    """
    prefix = subprocess.run(
        ['git', 'rev-parse', '--show-prefix'],
        capture_output=True, text=True, check=False,
    ).stdout.strip()
    out = subprocess.run(
        ['git', 'log', '--format=C|%ci', '--name-only', '--'] + paths,
        capture_output=True, text=True, check=False,
    ).stdout
    dates = {}
    current = None
    for line in out.split('\n'):
        if line.startswith('C|'):
            current = line[2:].strip()
        elif line.strip() and current:
            name = line.strip()
            if prefix and name.startswith(prefix):
                name = name[len(prefix):]
            dates.setdefault(name, current)
    return dates


def imports_of(path):
    """The lib files a source file imports, and their imports, and so on."""
    seen = set()
    queue = [path]
    while queue:
        here = queue.pop()
        if here in seen or not os.path.exists(here):
            continue
        seen.add(here)
        try:
            src = open(here, encoding='utf-8').read()
        except OSError:
            continue
        for name in ASTUCT_IMPORT.findall(src):
            queue.append(os.path.join('lib', name))
        for name in RELATIVE_IMPORT.findall(src):
            queue.append(os.path.normpath(os.path.join(os.path.dirname(here), name)))
    return {p for p in seen if p.startswith('lib/') and p.endswith('.dart')}


def main():
    # A shallow clone carries one date for every file, so every master looks
    # fresh. That is the failure this check exists to catch, committed by the
    # check itself, so it refuses to answer instead.
    shallow = subprocess.run(
        ['git', 'rev-parse', '--is-shallow-repository'],
        capture_output=True, text=True, check=False,
    ).stdout.strip()
    if shallow == 'true':
        print(
            'golden_freshness: this is a shallow clone, so it has no dates to '
            'compare. Check out with fetch-depth: 0.'
        )
        return 1

    listing = '--list' in sys.argv
    tests = sorted(
        os.path.join('test', f) for f in os.listdir('test') if f.endswith('.dart')
    )
    # golden file -> the tests that record it
    owners = {}
    for path in tests:
        src = open(path, encoding='utf-8').read()
        for golden in GOLDEN_CALL.findall(src):
            name = golden.split('/')[-1]
            owners.setdefault(os.path.join('test', 'goldens', name), set()).add(path)

    # Walked, not listed: a master may sit in a subfolder of goldens/, and a
    # check that only sees the top level reports those as never recorded.
    goldens = sorted(
        os.path.join(root, f)
        for root, _, files in os.walk(os.path.join('test', 'goldens'))
        for f in files
        if f.endswith('.png')
    )
    dates = git_dates(['lib', 'test'])

    # The reach of a test file is read once. Recomputing it per golden walked
    # the whole import graph hundreds of times and took longer than the run it
    # was meant to guard.
    reach_cache = {}

    def reach_of(test):
        if test not in reach_cache:
            reach_cache[test] = imports_of(test)
        return reach_cache[test]

    if listing:
        for g in goldens:
            print('%-58s %s' % (g, dates.get(g, 'never committed')))
        return 0

    stale = []
    orphans = []
    for golden in goldens:
        recorded = dates.get(golden)
        if recorded is None:
            orphans.append('%s: not in git, so it cannot be compared' % golden)
            continue
        reach = set()
        for test in owners.get(golden, ()):
            reach |= reach_of(test)
        for path in sorted(reach):
            touched = dates.get(path)
            if touched and touched > recorded:
                stale.append(
                    '%s\n    master %s\n    %s changed %s'
                    % (golden, recorded, path, touched)
                )
                break

    if '--tests' in sys.argv:
        # The worklist for the round that records them: one line per test file,
        # the count of stale masters it owns, and the command that records it.
        # A file is the unit because a file run on its own is reproducible.
        per_test = {}
        for golden in goldens:
            recorded = dates.get(golden)
            if recorded is None:
                continue
            for test in owners.get(golden, ()):
                reach = reach_of(test)
                if any(
                    dates.get(path) and dates[path] > recorded for path in reach
                ):
                    per_test[test] = per_test.get(test, 0) + 1
        print('== %d test files to record, most stale masters first' % len(per_test))
        for test, count in sorted(per_test.items(), key=lambda kv: -kv[1]):
            print('  %2d  flutter test %s --update-goldens' % (count, test))
        return 0

    if orphans:
        print('== not committed:')
        for line in orphans:
            print('  ' + line)
    if stale:
        print('== stale masters: %d of %d' % (len(stale), len(goldens)))
        for line in stale:
            print('  ' + line)
        print(
            '\nA master older than the screen it draws is not red, it is wrong:'
            '\nre-record it in the same commit as the change, or delete it.'
        )
        return 1

    print('golden_freshness: %d masters, every one newer than what it draws'
          % len(goldens))
    return 0


if __name__ == '__main__':
    sys.exit(main())
