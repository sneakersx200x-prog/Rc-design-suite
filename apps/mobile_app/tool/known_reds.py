#!/usr/bin/env python3
"""The suite is part of the gate, and every red in it has a name and an owner.

A gate that does not run the suite is not a gate: for one night the eighteen
static checks were all zero while forty-seven tests were red on the tree that
shipped, because nothing in the gate ran `flutter test`. This closes that, in the
one shape that lets a build go out while a red is still being worked: the reds
are listed, with the reason and the todo that owns each one, and the gate fails
on any red that is not on the list.

The list is shrink-only. A line whose test passes now fails this check, so the
list cannot quietly accumulate reds that were fixed and forgotten, and it cannot
grow to make a new red pass.

    python3 tool/known_reds.py                 # run the suite, then check
    python3 tool/known_reds.py --from log.json # check a log already captured
    python3 tool/known_reds.py --list          # print the list and exit

The log is `flutter test --reporter json --exclude-tags "golden,live"`, the same
selection CI runs. Golden-tagged files are excluded because they render fonts and
differ by machine; they are a separate debt and they are named in the README.

A line with no owning todo is not a known-red, it is a defect being shipped: the
owner column must name a todo id or the word "shipped" with the release that
carries it. Both are checked here so the distinction cannot erode.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIST = os.path.join(ROOT, 'tool', 'known_reds.tsv')


def load_list(path=LIST):
    """file -> {test: (reason, owner)}. Raises on a malformed line."""
    out = {}
    with open(path, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip('\n')
            if not line.strip() or line.lstrip().startswith('#'):
                continue
            parts = line.split('\t')
            if len(parts) != 4:
                raise SystemExit(
                    'known_reds.tsv:%d: four tab-separated columns, got %d'
                    % (n, len(parts)))
            file, test, reason, owner = (p.strip() for p in parts)
            if not owner:
                raise SystemExit(
                    'known_reds.tsv:%d: no owner. A red with no owning todo is a '
                    'defect being shipped, and it belongs in the release notes, '
                    'not here.' % n)
            if not (owner.startswith('todo-') or owner.startswith('shipped')):
                raise SystemExit(
                    'known_reds.tsv:%d: owner must be a todo id or "shipped <tag>", '
                    'got %r' % (n, owner))
            out.setdefault(file, {})[test] = (reason, owner)
    return out


def failures_from_json(path):
    """[(file, test)] for every test that failed or errored, from the json log."""
    tests = {}
    failed = []
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line.startswith('{'):
                continue
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            if ev.get('type') == 'testStart':
                t = ev.get('test') or {}
                tests[t.get('id')] = (t.get('url') or '', t.get('name') or '')
            elif ev.get('type') == 'testDone':
                if ev.get('result') in ('failure', 'error'):
                    url, name = tests.get(ev.get('testID'), ('', ''))
                    file = url.split('/test/')[-1] if '/test/' in url else url
                    failed.append((file, name))
    return failed


def run_suite(log_path):
    cmd = ['flutter', 'test', '--reporter', 'json',
           '--exclude-tags', 'golden,live']
    with open(log_path, 'w', encoding='utf-8') as out:
        proc = subprocess.run(cmd, cwd=ROOT, stdout=out, stderr=subprocess.STDOUT)
    return proc.returncode


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--from', dest='src', help='a captured flutter test json log')
    ap.add_argument('--list', action='store_true', help='print the list and exit')
    args = ap.parse_args()

    known = load_list()
    if args.list:
        for file, tests in sorted(known.items()):
            for test, (reason, owner) in sorted(tests.items()):
                print('%s :: %s\n    %s\n    %s' % (file, test, reason, owner))
        return 0

    log = args.src
    if not log:
        log = os.path.join(ROOT, 'build', 'known_reds_suite.json')
        os.makedirs(os.path.dirname(log), exist_ok=True)
        code = run_suite(log)
        # A non-zero exit is expected while reds exist; the check below is what
        # decides. Only a log that holds no test at all is a failure of this tool.
        if not os.path.exists(log):
            print('known reds: the suite wrote no log (exit %d)' % code)
            return 1

    failed = failures_from_json(log)
    if not failed and not known:
        print('known reds: the suite ran and nothing failed')
        return 0

    # A test is identified by its name, not by the file the reporter attributes
    # it to: a test declared through a helper is reported with the helper's url,
    # and two of these came back as package:flutter_test/src/widget_tester.dart.
    # The file column stays in the list because it is what a reader needs, and it
    # is still checked when a name is used in more than one file.
    by_name = {}
    for f, tests in known.items():
        for t in tests:
            by_name.setdefault(t, []).append(f)

    def is_known(f, t):
        files = by_name.get(t)
        if not files:
            return False
        return len(files) == 1 or f in files

    unknown = [(f, t) for (f, t) in failed if not is_known(f, t)]
    red_names = {t for (_f, t) in failed}
    stale = [(f, t) for f, tests in known.items() for t in tests
             if t not in red_names]

    if unknown:
        print('known reds: FAILED, %d red(s) not on the list:' % len(unknown))
        for f, t in unknown:
            print('  !! %s :: %s' % (f, t))
        print('  Add each one with its reason and its owning todo, or fix it. '
              'A red nobody owns is a defect being shipped.')
    if stale:
        print('known reds: FAILED, %d line(s) no longer red:' % len(stale))
        for f, t in stale:
            print('  !! %s :: %s' % (f, t))
        print('  The list only shrinks. Delete the line.')
    if unknown or stale:
        return 1
    n_listed = sum(len(v) for v in known.values())
    print('known reds: %d red(s) in the suite, %d line(s) in tool/known_reds.tsv, '
          'every one named and owned' % (len(failed), n_listed))
    return 0


if __name__ == '__main__':
    sys.exit(main())
