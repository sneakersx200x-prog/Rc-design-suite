#!/usr/bin/env python3
"""Shared state, reset by the file that touches it.

A test that is green in the suite and red on its own is a test leaning on
another one's state, and it is the shape that bit us on 24 Dec: a singleton
left set by one test made the next one pass for the wrong reason, and the file
alone said nothing worked.

Four objects in this app outlive a widget: the footing project, the pile-cap
project, the store's debounce timer, and the opening's played flag. A test file
that reads or writes one of them has to reset it, or the next file inherits it.

This checks the test files, not the app: for every file that holds a test and
names one of those objects, the reset has to be there and its own import has to
be in the file - an inserted `dispose()` with no import does not compile, and a
reset nobody calls is a comment.

Usage, from apps/mobile_app:
  python3 tool/test_state.py
"""

import os
import re
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEST = os.path.join(APP, 'test')

# symbol: (the reset that must be in the file, the file that declares it)
SHARED = {
    'FootingsProject': ('FootingsProject.resetShared', 'footings_project.dart'),
    'PileCapProject': ('PileCapProject.resetShared', 'pile_cap_project.dart'),
    'CombinedFootingProject': ('CombinedFootingProject.resetShared',
                               'combined_footing_project.dart'),
    'StairsProject': ('StairsProject.resetShared', 'stairs_project.dart'),
    'StartIntro': ('StartIntro.playedThisRun = false', 'design/start_screen.dart'),
    'AppState.instance.store': ('store.dispose()', 'app_state.dart'),
}

TESTS = re.compile(r'\b(?:test|testWidgets)\(')


def main():
    if not os.path.isdir(TEST):
        print('test_state: run me from apps/mobile_app')
        return 2
    failures = []
    checked = 0
    for name in sorted(os.listdir(TEST)):
        if not name.endswith('.dart'):
            continue
        text = open(os.path.join(TEST, name), encoding='utf-8',
                    errors='replace').read()
        if not TESTS.search(text):
            continue  # a helper, not a test file: the file that holds the test
            # resets it
        checked += 1
        for symbol, (reset, defining) in SHARED.items():
            if symbol not in text:
                continue
            if reset not in text:
                failures.append(
                    'test/%s holds a test and uses %s without %s: whatever it '
                    'leaves set, the next file inherits' % (name, symbol, reset))
            if defining not in text:
                failures.append(
                    'test/%s uses %s and does not import %s'
                    % (name, symbol, defining))
    if failures:
        print('test_state: FAILED (%d)' % len(failures))
        for f in failures:
            print('  !! ' + f)
        return 1
    print('test_state: %d test files, every shared object they touch is reset'
          % checked)
    return 0


if __name__ == '__main__':
    sys.exit(main())
