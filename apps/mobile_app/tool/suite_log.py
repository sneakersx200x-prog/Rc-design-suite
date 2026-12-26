#!/usr/bin/env python3
"""Turn `flutter test --reporter json` into the lines a reader needs.

The job log needs admin rights to read, so the failing tests go into an issue
built from this file. The JSON is already there for tool/known_reds.py; this
reads the same stream once more so there is one run, not two.

    flutter test --reporter json > /tmp/suite.json || true
    python3 tool/suite_log.py --from /tmp/suite.json > /tmp/test-output.txt
"""
from __future__ import annotations

import argparse
import json
import sys


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--from', dest='path', required=True)
    args = ap.parse_args()

    names: dict[int, str] = {}
    of_suite: dict[int, int] = {}
    suites: dict[int, str] = {}
    failed: list[tuple[str, str, str]] = []
    with open(args.path, encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                e = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(e, dict):
                continue
            t = e.get('type')
            if t == 'suite':
                suites[e['suite']['id']] = e['suite']['path']
            elif t == 'testStart':
                names[e['test']['id']] = e['test']['name']
                of_suite[e['test']['id']] = e['test'].get('suiteID', 0)
            elif t == 'testDone':
                if e.get('hidden'):
                    continue
                if e.get('result') in ('failure', 'error'):
                    failed.append((
                        suites.get(of_suite.get(e.get('testID', -1), -1), ''),
                        names.get(e.get('testID', -1), '?'),
                        e.get('result', ''),
                    ))
            elif t == 'error':
                name = names.get(e.get('testID', -1), '?')
                print(f'{name} [E]')
                print('  ' + (e.get('error') or '').strip().replace('\n', '\n  '))

    for path, name, result in failed:
        print(f'{name} [{result}]')
    if failed:
        print('Failing tests:')
        for path, name, _ in failed:
            print(f'  {path}: {name}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
