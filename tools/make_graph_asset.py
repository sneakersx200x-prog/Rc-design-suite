"""Turn the formula graph into the line-oriented asset the app loads.

The app cannot hold the graph as one JSON object: it is 606k formulas, and
decoding them all at once costs more memory than the screens need. One line per
cell lets the app read the sheets it needs and stream the rest.

  line 1        : #names
  name <TAB> target            (defined names, workbook scope)
  line N        : #cells
  sheet <TAB> ref <TAB> formula

Run: python3 tools/make_graph_asset.py tools/graph/build334.graph.json.gz
"""
import gzip
import json
import sys


def main(argv):
    src = argv[1]
    dst = src.replace('.graph.json.gz', '.graph.tsv.gz')
    with gzip.open(src, 'rt', encoding='utf-8') as fh:
        graph = json.load(fh)
    with gzip.open(dst, 'wt', encoding='utf-8') as out:
        out.write('#names\n')
        for k, v in graph['names'].items():
            out.write(f'{k}\t{v}\n')
        out.write('#cells\n')
        n = 0
        for sheet, cells in graph['sheets'].items():
            for ref, formula in cells.items():
                out.write(f'{sheet}\t{ref}\t{formula}\n')
                n += 1
    print(f'{dst}: {n} cells')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
