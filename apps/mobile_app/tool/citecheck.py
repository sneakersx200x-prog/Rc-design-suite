#!/usr/bin/env python3
"""Check the clause numbers the app cites against a list we have verified.

Why this exists: the app cited the punching clause as 4-2-4-2-3, and there is no
such clause - the text is 4-2-2-3. The same wrong number was in the workbook, so
neither was caught by reading the other, and inside one program two files cited
the same check with two different numbers. A reader who finds one wrong number
stops trusting the other.

What it does:

  * every citation in lib/ must be in tool/citations.txt, which is the list of
    numbers that have been read in the code and written down once;
  * a number on the FORBIDDEN list fails outright, whatever the allowlist says,
    because those are the ones already known to be wrong.

A new citation is not a failure of this script: add the number to the list after
reading the clause, in the same commit that uses it.

Usage: python3 tool/citecheck.py [--root lib] [--allow tool/citations.txt]
"""

import argparse
import pathlib
import re
import sys

# Numbers that do not exist in ECP 203-2025, with the right one beside them.
FORBIDDEN = {
    "4-2-4-2-3": "the punching clause is 4-2-2-3 (pp. 4-25 to 4-29)",
    "4-2-2-3-2": "the punching clause is 4-2-2-3; there is no -2",
}

# A citation looks like 4-2-2-3, or 6-71 where the code prints it without the
# separators. Two-segment numbers are only read on a line that says it is citing
# something, otherwise 150-200 and 35-40 come back as clauses.
LONG = re.compile(r"\b([2-9])-(\d+)-(\d+)((?:-\d+)*)\b")
SHORT = re.compile(r"\b(4|6)-(\d{2})\b")
CUE = re.compile(r"\b(cl|clause|ECP|Eq|p\.|pp\.|§|table)\b", re.I)


def read_allow(path):
    """The verified numbers, and the ones the app cites without a reading.

    Two groups, not one: a number nobody has read is not the same claim as a
    number that was read, and a list that mixes them stops meaning anything.
    """
    verified, pending = set(), set()
    if not path.exists():
        return verified, pending
    where = None
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith("#"):
            head = line.lstrip("# ").strip().lower()
            if head.startswith("verified"):
                where = verified
            elif head.startswith("pending"):
                where = pending
            continue
        if where is not None:
            where.add(line)
    return verified, pending


def citations_in(text):
    """Every clause-shaped number on a line, with the line number."""
    for number, line in enumerate(text.splitlines(), start=1):
        for m in LONG.finditer(line):
            yield m.group(0), number
        if CUE.search(line):
            for m in SHORT.finditer(line):
                yield m.group(0), number


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="lib")
    ap.add_argument("--allow", default="tool/citations.txt")
    args = ap.parse_args()

    verified, pending = read_allow(pathlib.Path(args.allow))
    allow = verified | pending
    files = sorted(pathlib.Path(args.root).rglob("*.dart"))
    bad = []
    unknown = []
    seen = set()
    for f in files:
        text = f.read_text(encoding="utf-8")
        for number, line in citations_in(text):
            seen.add(number)
            if number in FORBIDDEN:
                bad.append((f, line, number))
            elif allow and number not in allow:
                unknown.append((f, line, number))

    print(
        f"citecheck: {len(files)} files, {len(seen)} distinct clause numbers "
        f"({len(verified & seen)} verified, {len(pending & seen)} pending a reading)"
    )
    for f, line, number in bad:
        print(f"  WRONG   {f}:{line}  {number} - {FORBIDDEN[number]}")
    for f, line, number in unknown:
        print(f"  UNREAD  {f}:{line}  {number} - on neither list in {args.allow}")
    if bad:
        print(f"\n{len(bad)} citation(s) name a clause that does not exist")
        return 1
    if unknown:
        print(f"\n{len(unknown)} citation(s) are on neither list")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
