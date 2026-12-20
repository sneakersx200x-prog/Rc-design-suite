"""Turn the formula graph and its cached values into the asset the app loads.

The app cannot hold the graph as one JSON object: it is 610k formulas, and
decoding them all at once costs more memory than any screen needs. One line per
cell lets the app stream the file and keep only the sheets a screen touches.

  #names
  name <TAB> target
  #sheet <TAB> sheet name
  ref <TAB> formula <TAB> value

The value column is the workbook's own cached value, JSON-encoded, empty when
the cell holds none. The app uses it for input cells, which carry no formula,
and to check its own arithmetic against the file's.

Run: python3 tools/make_graph_asset.py tools/graph/build334.graph.json.gz \
                                 tools/graph/build334.expected.json.gz
"""
import gzip
import json
import sys


def main(argv):
    src, exp = argv[1], argv[2]
    dst = src.replace('.graph.json.gz', '.graph.tsv.gz')
    with gzip.open(src, 'rt', encoding='utf-8') as fh:
        graph = json.load(fh)
    with gzip.open(exp, 'rt', encoding='utf-8') as fh:
        expected = json.load(fh)
    values = expected['sheets']
    with gzip.open(dst, 'wt', encoding='utf-8') as out:
        out.write('#names\n')
        for k, v in graph['names'].items():
            out.write(f'{k}\t{v}\n')
        n = 0
        sheets = set(graph['sheets']) | set(values)
        for sheet in sheets:
            cells = graph['sheets'].get(sheet, {})
            vals = values.get(sheet, {})
            out.write(f'#sheet\t{sheet}\n')
            # Every cell of the sheet, formula or not: the cells that carry a
            # value and no formula are the inputs, and without them nothing
            # recomputes. A formula cell's own cached value is not carried: the
            # app recomputes it, and the cached copy is only an oracle, which
            # the committed expected file holds.
            for ref in set(cells) | set(vals):
                formula = cells.get(ref, '')
                v = None if formula else vals.get(ref)
                out.write(f'{ref}\t{formula}\t'
                          f'{"" if v is None else json.dumps(v, ensure_ascii=False)}\n')
                n += 1
    print(f'{dst}: {n} cells')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
