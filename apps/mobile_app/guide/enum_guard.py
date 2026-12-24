#!/usr/bin/env python3
"""The generated enum must declare every status its JSON uses.

The generator emits only the statuses a guide actually uses, which keeps the app
from answering for cases it never sees - but it also means a status added to a
JSON and left out of the generator's order list produces Dart that does not
compile. This reads both sides and fails when they disagree.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(HERE, '..', 'lib')

PAIRS = [('walls-guide.json', 'wall_guide.dart', 'WallStepStatus'),
         ('beams-guide.json', 'beam_guide.dart', 'BeamStepStatus'),
         ('columns-guide.json', 'column_guide.dart', 'ColumnStepStatus'),
         ('footings-guide.json', 'footing_guide.dart', 'FootingStepStatus'),
         ('slabs-guide.json', 'slab_guide.dart', 'SlabStepStatus')]


def statuses(path):
    d = json.load(open(path, encoding='utf8'))
    items = d['elements'] if 'elements' in d else [d]
    out = set()
    for it in items:
        for s in it.get('steps', []):
            out.add(s.get('status', 'missing'))
    return out


def main():
    bad = 0
    for js, dart, enum in PAIRS:
        used = statuses(os.path.join(HERE, js))
        src = open(os.path.join(LIB, dart), encoding='utf8').read()
        m = re.search(r'enum %s \{([^}]*)\}' % enum, src)
        if not m:
            print('%s: enum %s not found' % (dart, enum))
            bad += 1
            continue
        declared = {x.strip() for x in m.group(1).split(',') if x.strip()}
        missing = used - declared
        for st in sorted(missing):
            print('%s: %s.%s is used in %s but not declared in the enum'
                  % (dart, enum, st, js))
            bad += 1
        for st in sorted(declared - used):
            print('%s: %s.%s is declared but no card in %s uses it'
                  % (dart, enum, st, js))
            bad += 1
    print('enum check: %d problems' % bad)
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
