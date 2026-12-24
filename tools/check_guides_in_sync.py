#!/usr/bin/env python3
"""Fails when the generated guide Dart is not what the guide JSON produces.

The guide JSON in apps/mobile_app/guide/ is the source of truth; lib/*_guide.dart
is generated from it by tools/gen_guides.py and is never edited by hand. A JSON
that is fixed without a regeneration leaves the screen on the old text, and
nothing in the app notices: the Dart still compiles, the tests still pass, and
the card still prints the wrong clause. This check closes that gap.

    python3 tools/check_guides_in_sync.py            # exit 1 on any drift
    python3 tools/check_guides_in_sync.py --json     # machine-readable

It regenerates every guide into a temporary directory and compares the result
with the committed file. With the Dart SDK on PATH (or DART=...) the comparison
is byte-for-byte, the same output a real run produces. Without the SDK it falls
back to comparing the files with whitespace ignored, which still catches every
content difference, and says so in the output.

Each guide JSON needs a generator here. A JSON that no generator reads can never
reach a screen, so it is reported as a gap rather than silently skipped.
"""
import argparse
import collections
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(ROOT, 'apps', 'mobile_app')
GUIDE_DIR = os.path.join(APP, 'guide')
LIB_DIR = os.path.join(APP, 'lib')
GEN = os.path.join(ROOT, 'tools', 'gen_guides.py')

# json file, generated dart file, gen_guides flag
PAIRS = [
    ('beams-guide.json', 'beam_guide.dart', '--beams'),
    ('columns-guide.json', 'column_guide.dart', '--columns'),
    ('footings-guide.json', 'footing_guide.dart', '--footings'),
    ('walls-guide.json', 'wall_guide.dart', '--walls'),
    ('slabs-guide.json', 'slab_guide.dart', '--slabs'),
]


def no_whitespace(text):
    return re.sub(r'\s+', '', text)


def string_literals(text):
    return re.findall(r"'((?:[^'\\]|\\.)*)'", text)


def dart_sdk():
    return os.environ.get('DART') or shutil.which('dart')


def stub_formatter(tmp):
    """A dart that does nothing, for machines without the SDK.

    gen_guides.py refuses to write an unformatted file, so the content check
    cannot run at all without a formatter. The stub lets the same generator run
    and the comparison fall back to whitespace-insensitive equality.
    """
    path = os.path.join(tmp, 'dart-noop')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write('#!/bin/sh\nexit 0\n')
    os.chmod(path, 0o755)
    return path


def regenerate(out_dir, dart):
    args = [sys.executable, GEN]
    for js, _dart, flag in PAIRS:
        args += [flag, os.path.join(GUIDE_DIR, js)]
    args += ['--out', out_dir]
    env = dict(os.environ, DART=dart)
    run = subprocess.run(args, capture_output=True, text=True, env=env, cwd=ROOT)
    if run.returncode != 0:
        raise SystemExit('gen_guides failed:\n%s\n%s'
                         % (run.stdout.strip(), run.stderr.strip()))


def compare(gen_path, repo_path, exact):
    gen_text = open(gen_path, encoding='utf-8').read()
    repo_text = open(repo_path, encoding='utf-8').read()
    if exact:
        return gen_text == repo_text, [], []
    if no_whitespace(gen_text) == no_whitespace(repo_text):
        return True, [], []
    a = collections.Counter(string_literals(gen_text))
    b = collections.Counter(string_literals(repo_text))
    missing = list((a - b).elements())      # in the JSON output, not on screen
    stale = list((b - a).elements())        # still on screen, gone from the JSON
    return False, missing, stale


def short(s, width=100):
    s = s.replace('\n', ' ')
    return s if len(s) <= width else s[:width] + '…'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()

    dart = dart_sdk()
    # A missing Dart SDK used to fall back to a whitespace-insensitive compare
    # through a stub formatter, and that fallback reported DRIFT on all five
    # files on a tree that was in sync: a gate that answers differently
    # depending on what is installed teaches people to disbelieve it. It fails
    # now, by name, and says what to do.
    if dart is None:
        print('no Dart SDK: neither DART nor dart on PATH, so the guide check '
              'cannot compare a regenerated file with the committed one. It '
              'fails rather than falling back to a weaker comparison that '
              'reports drift which is not there.')
        return 1
    exact = True
    tmp = tempfile.mkdtemp(prefix='guide-sync-')
    try:
        regenerate(tmp, dart or stub_formatter(tmp))
        results = []
        for js, dart_name, _flag in PAIRS:
            gen_path = os.path.join(tmp, dart_name)
            repo_path = os.path.join(LIB_DIR, dart_name)
            if not os.path.exists(gen_path):
                results.append({'json': js, 'dart': dart_name, 'ok': False,
                                'error': 'generator wrote no file'})
                continue
            if not os.path.exists(repo_path):
                results.append({'json': js, 'dart': dart_name, 'ok': False,
                                'error': 'committed dart is missing'})
                continue
            ok, missing, stale = compare(gen_path, repo_path, exact)
            results.append({'json': js, 'dart': dart_name, 'ok': ok,
                            'missing_from_screen': [short(s) for s in missing[:5]],
                            'missing_count': len(missing),
                            'stale_on_screen': [short(s) for s in stale[:5]],
                            'stale_count': len(stale)})
        generated = {js for js, _d, _f in PAIRS}
        orphans = sorted(f for f in os.listdir(GUIDE_DIR)
                         if f.endswith('.json') and f not in generated)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    bad = [r for r in results if not r['ok']]
    if a.json:
        print(json.dumps({'mode': 'exact' if exact else 'whitespace',
                          'ok': not bad, 'results': results,
                          'json_without_generator': orphans}, ensure_ascii=False,
                         indent=2))
        return 1 if bad else 0

    mode = 'byte-for-byte' if exact else 'whitespace-insensitive (no Dart SDK)'
    if not a.quiet:
        print('comparing %d guide files, %s' % (len(PAIRS), mode))
    for r in results:
        if r['ok']:
            if not a.quiet:
                print('  ok      %s -> %s' % (r['json'], r['dart']))
            continue
        print('  DRIFT   %s -> %s' % (r['json'], r['dart']))
        if 'error' in r:
            print('          %s' % r['error'])
            continue
        if r['missing_count']:
            print('          %d string(s) in the JSON that the screen does not have'
                  % r['missing_count'])
            for s in r['missing_from_screen']:
                print('            + %s' % s)
        if r['stale_count']:
            print('          %d string(s) on the screen that the JSON no longer has'
                  % r['stale_count'])
            for s in r['stale_on_screen']:
                print('            - %s' % s)
    if orphans:
        print('guide JSON with no generator (cannot reach a screen): %s'
              % ', '.join(orphans))
    if bad:
        print('\n%d of %d guide files are out of sync. Run tools/gen_guides.py.'
              % (len(bad), len(PAIRS)))
        return 1
    if not a.quiet:
        print('\nall guide files match their JSON.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
