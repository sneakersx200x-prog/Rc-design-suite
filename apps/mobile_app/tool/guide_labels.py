#!/usr/bin/env python3
"""Count the guide JSONs' clause slots that name a sheet rule as a code clause.

The guide JSON is the source the five guide screens are generated from. Each
step carries `clauses`, and a pair in it is [reference, page]: the first element
is the clause, table or figure, the second is the page it sits on. Reading the
pair as two clause numbers is how a page like 4-68 gets counted as a clause - it
has the shape and not the meaning.

This reads the first element only, skips a reference that says it is a table or
a figure, and counts the ones whose number the register records as a sheet rule
with nothing beside it saying so.

Usage: python3 tool/guide_labels.py [--list FILE]
"""

import argparse
import importlib.util
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
GUIDES = ("beams", "columns", "footings", "slabs", "walls")
TABLE = re.compile(r"(جدول|شكل|table|figure|fig\.)", re.I)
NUM = re.compile(r"(?<![\d-])(\d+-\d+(?:-\d+)*(?:-[a-z])?)(?![\d-])")


def load_citecheck():
    spec = importlib.util.spec_from_file_location(
        "citecheck", ROOT / "tool" / "citecheck.py"
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def sheet_rules(cc):
    verified, pending, workbook, printed, absent = cc.read_allow(
        ROOT / "tool" / "citations.txt"
    )
    read = verified | pending | printed | absent
    return {n for n in workbook if n not in read}


def walk(node, rules, out, where):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "clauses" and isinstance(value, list):
                for pair in value:
                    ref = pair[0] if isinstance(pair, list) and pair else pair
                    ref = str(ref)
                    if TABLE.search(ref):
                        continue
                    for m in NUM.finditer(ref):
                        if m.group(1) not in rules:
                            continue
                        after = ref[m.end():]
                        if "قاعدة شيت" in ref or "sheet rule" in ref.lower():
                            continue
                        if re.match(r"\s*\([^)]*[^)\s][^)]*\)", after):
                            continue
                        out.append((where, m.group(1), ref))
            else:
                walk(value, rules, out, where)
    elif isinstance(node, list):
        for item in node:
            walk(item, rules, out, where)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--list", metavar="FILE")
    ap.add_argument("--write-baseline", action="store_true")
    args = ap.parse_args()
    cc = load_citecheck()
    rules = sheet_rules(cc)
    rows = []
    for name in GUIDES:
        path = ROOT / "guide" / ("%s-guide.json" % name)
        if not path.exists():
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        out = []
        walk(data, rules, out, "%s-guide.json" % name)
        rows += out
        print("%-18s %d" % (name, len(out)))
    print(
        "guide_labels: %d clause slot(s) in the five JSONs name a sheet rule "
        "with nothing beside it saying so" % len(rows)
    )
    if args.write_baseline:
        lines = []
        for name in GUIDES:
            lines.append("%s %d" % (name, sum(1 for r in rows if r[0] == "%s-guide.json" % name)))
        pathlib.Path(ROOT / "tool" / "guide-label-baseline.txt").write_text(
            "# Clause slots in the guide JSONs that still name a sheet rule as a clause\n"
            "# of the code. This count only shrinks: a commit that raises it is adding a\n"
            "# claim nobody read. Regenerate with:\n"
            "#   python3 tool/guide_labels.py --write-baseline\n"
            + "\n".join(lines) + "\n",
            encoding="utf-8",
        )
        print("baseline written")
        return 0

    base = {}
    bpath = ROOT / "tool" / "guide-label-baseline.txt"
    if bpath.exists():
        for line in bpath.read_text(encoding="utf-8").splitlines():
            line = line.split("#")[0].strip()
            if line:
                k, v = line.rsplit(None, 1)
                base[k] = int(v)
    over = []
    for name in GUIDES:
        now = sum(1 for r in rows if r[0] == "%s-guide.json" % name)
        was = base.get(name, 0)
        if now > was:
            over.append("%s: %d, baseline %d" % (name, now, was))
    if over:
        print("guide_labels: over baseline - a slot names a sheet rule as a code clause")
        for line in over:
            print("  " + line)
        return 1
    if args.list:
        pathlib.Path(args.list).write_text(
            "\n".join("%s\t%s\t%s" % r for r in rows) + "\n",
            encoding="utf-8",
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
