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
LONG = re.compile(r"(?<![\d-])([2-9])-(\d+)-(\d+)((?:-\d+)*)\b")
SHORT = re.compile(r"(?<![\d-])(4|6)-(\d{2})\b")
CUE = re.compile(r"\b(cl|clause|ECP|Eq|p\.|pp\.|§|table)\b", re.I)


def read_allow(path):
    """The verified numbers, and the ones the app cites without a reading.

    Two groups, not one: a number nobody has read is not the same claim as a
    number that was read, and a list that mixes them stops meaning anything.
    """
    verified, pending, workbook = set(), set(), {}
    printed = set()
    if not path.exists():
        return verified, pending, workbook, printed
    where = None
    for raw in path.read_text().splitlines():
        # A group header is a comment that starts in the first column. A wrapped
        # sentence inside a header ("#   printed as if it were...") is prose, and
        # reading it as a header moved 139 workbook numbers into the wrong list.
        indented = raw.startswith("#   ")
        line = raw.strip()
        if not line:
            continue
        if line.startswith("#"):
            if indented:
                continue
            head = line.lstrip("# ").strip().lower()
            if head.startswith("verified"):
                where = verified
            elif head.startswith("pending"):
                where = pending
            elif head.startswith("workbook"):
                where = workbook
            elif head.startswith("printed"):
                where = printed
            continue
        if where is workbook:
            # A workbook number without its cell is a classification with no
            # evidence, which is the same as pending under a better name.
            number, _, cell = line.partition("|")
            workbook[number.strip()] = cell.strip()
        elif where is printed:
            printed.add(line.partition("|")[0].strip())
        elif where is not None:
            where.add(line)
    return verified, pending, workbook, printed


# A number that looks like a clause but is not one: "p.6-80" and "printed 6-67"
# are pages of the print, and "Eq 4-71-b" is an equation, not a clause. Both
# were counted as citations, which put five numbers on the pending list that
# nobody could ever read as clauses.
PAGE = re.compile(r"(?:\bp\.|\bpp\.|\bprinted\s*|\bpages?\b|\bto\s*)$", re.I)
EQ = re.compile(r"-[a-z]\b")


def _is_page_or_equation(line, m):
    if PAGE.search(line[max(0, m.start() - 24) : m.start()]):
        return True
    return bool(EQ.match(line[m.end() :]))


def citations_in(text):
    """Every clause-shaped number on a line, with the line number."""
    for number, line in enumerate(text.splitlines(), start=1):
        for m in LONG.finditer(line):
            if _is_page_or_equation(line, m):
                continue
            yield m.group(0), number
        if CUE.search(line):
            for m in SHORT.finditer(line):
                if _is_page_or_equation(line, m):
                    continue
                yield m.group(0), number


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="lib")
    ap.add_argument("--allow", default="tool/citations.txt")
    args = ap.parse_args()

    verified, pending, workbook, printed = read_allow(pathlib.Path(args.allow))
    allow = verified | pending | set(workbook) | printed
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
        f"({len(verified & seen)} read in the code, "
        f"{len(set(workbook) & seen)} from a workbook cell, "
        f"{len(pending & seen)} pending a reading, "
        f"{len(printed & seen)} a printed-order note)"
    )
    for f, line, number in bad:
        print(f"  WRONG   {f}:{line}  {number} - {FORBIDDEN[number]}")
    for f, line, number in unknown:
        print(f"  UNREAD  {f}:{line}  {number} - on neither list in {args.allow}")
    if bad:
        print(f"\n{len(bad)} citation(s) name a clause that does not exist")
        return 1
    empty = [n for n, cell in workbook.items() if not cell]
    if empty:
        print(
            f"\n{len(empty)} workbook number(s) with no cell named: "
            + ", ".join(sorted(empty)[:8])
        )
    if unknown:
        print(f"\n{len(unknown)} citation(s) are on neither list")
    if empty:
        return 1
    if unknown:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
