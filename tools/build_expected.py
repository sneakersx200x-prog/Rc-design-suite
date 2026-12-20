#!/usr/bin/env python3
"""Compile the workbook into the two artifacts CI needs, and nothing else.

  tools/graph/build311.graph.json.gz     the formula graph: sheet, cell, formula
  tools/graph/build311.expected.json.gz  the answers: sheet, cell, cached value

The workbook itself never enters the repository. Both artifacts carry the same
source stamp (file name, build tag, sha256), and the gate refuses to compare
artifacts whose stamps differ, so expected values from one build can never be
used to bless a graph from another.

Usage:
  python3 tools/build_expected.py WORKBOOK.xlsx [--out-dir tools/graph]
"""
import gzip
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from graph_compile import Workbook, coerce, run_with_big_stack  # noqa: E402


def source_stamp(path):
    with open(path, 'rb') as fh:
        sha = hashlib.sha256(fh.read()).hexdigest()
    name = os.path.basename(path)
    m = re.search(r'build\d+', name)
    return {'file': name, 'build': m.group(0) if m else 'unknown', 'sha256': sha}


def main(argv):
    path = argv[1]
    out_dir = HERE + '/graph'
    if '--out-dir' in argv:
        out_dir = argv[argv.index('--out-dir') + 1]
    os.makedirs(out_dir, exist_ok=True)
    stamp = source_stamp(path)
    wb = Workbook(path)
    graph = {'source': stamp, 'names': dict(wb.names), 'sheets': {}}
    expected = {'source': stamp, 'sheets': {}}
    for sheet in wb.parts:
        cells = wb.sheet(sheet)
        f_cells, v_cells = {}, {}
        for ref, c in cells.items():
            if c['f']:
                f_cells[ref] = c['f']
            # Every cell that carries a value is stored, not only the formula
            # cells: the inputs are values too, and without them nothing can be
            # recomputed.
            if c['v'] is not None:
                v_cells[ref] = c['v']
        if f_cells:
            graph['sheets'][sheet] = f_cells
        if v_cells:
            expected['sheets'][sheet] = v_cells
    tag = stamp['build']
    gp = os.path.join(out_dir, f'{tag}.graph.json.gz')
    ep = os.path.join(out_dir, f'{tag}.expected.json.gz')
    for p, obj in ((gp, graph), (ep, expected)):
        with gzip.open(p, 'wt', encoding='utf-8') as fh:
            json.dump(obj, fh, ensure_ascii=False, separators=(',', ':'))
    n = sum(len(v) for v in graph['sheets'].values())
    for p in (gp, ep):
        print(f'{p}: {os.path.getsize(p) / 1e6:.2f} MB')
    print(f'cells: {n} formula cells across {len(graph["sheets"])} sheets, '
          f'source {stamp["build"]} sha {stamp["sha256"][:12]}')
    return 0


if __name__ == '__main__':
    sys.exit(run_with_big_stack(main, sys.argv))
