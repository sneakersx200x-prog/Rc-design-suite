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

# The books a citation can belong to. 202 is ECP 202 (2007), soil mechanics and
# foundations: the footing files cite its 3-5-3 for bearing and settlement, and a
# register that knows only 203 and 201 reads a 202 clause as a 203 one and calls
# it missing.
BOOKS = frozenset(("201", "202", "203"))

# Numbers that do not exist in ECP 203-2025, with the right one beside them.
FORBIDDEN = {
    "4-2-4-2-3": "the punching clause is 4-2-2-3 (pp. 4-25 to 4-29)",
    "4-2-2-3-2": "the punching clause is 4-2-2-3; there is no -2",
    "4-2-4-5-4-1": "a transposition of 4-2-5-4-1 (the overlap joint, printed p. 4-57)",
    "6-6-8-2-3": "not printed: chapter 6-6 has only 6-6-1 (p.6-64) and 6-6-2 "
    "(p.6-65). The hoop-spacing rule for limited-ductility frame columns is "
    "6-8-2-2-3, p.6-84 - a COLUMN clause, so a walls site states the subject "
    "and cites no number rather than pointing a wall rule at a column one",
    "6-8-2-3-6": "not printed; 6-8-2-3 has three sub-clauses under it, the last "
    "on p.6-89. The joint clause it was cited for is 6-9-5, p.6-97 - cite that "
    "for what it is, and do not attach a sub-clause to it by shape",
    # 6-40 is not here. It is an equation number (Eq [6-40], M_add = P_u*delta_av,
    # printed p.6-49 with Eq [6-41]) and also a figure number on p.6-96, so a
    # citation of it is a reference to an equation, not a claim about a clause.
    # It sits in the register's references group, which the checker reports and
    # does not fail. A number that is merely wrong stays here.
    "7-3-7-1": "a transposition of 7-3-3-1, the minimum clear spacing between "
    "bars, printed p.7-6. Re-point to 7-3-3-1",
    "6-7-1-3": "not printed: 6-7-1 «اعتبارات عامة» (p.6-69) has no numbered "
    "sub-clauses and the contents go straight to 6-7-2. State the rule, no number",
    "4-3-1-5-2": "not printed: 4-3-1 has three sub-clauses - -1 deflection, -2 "
    "the allowable limits, -3 the span/depth ratios. Eq 4-82 is 4-3-1-3-2, p.4-66",
    "6-4-2-1": "the contents page goes 6-4-2 then 6-4-3; the four bracing "
    "conditions are numbered items under 6-4-2 (printed p. 6-41). Re-point by "
    "subject: lateral restraint -> 6-4-2",
    "6-4-2-2": "same: a numbered item under 6-4-2, not a clause. Lateral "
    "restraint -> 6-4-2; minimum eccentricity -> 6-4-3",
    "6-4-2-3": "same: a numbered item under 6-4-2, not a clause. Short columns "
    "-> 6-4-4 (Eq 6-32a, 6-32b, Table 6-7)",
    "6-4-2-4": "same: a numbered item under 6-4-2, not a clause. Slender "
    "columns -> 6-4-5, with its own 6-4-5-1 and 6-4-5-2",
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
    absent = set()
    # A number that names an equation, a figure or a table is not a clause and
    # never becomes a citation. It is kept here with its reason, so the checker
    # says what it is instead of either failing it or dropping it: a reference
    # that vanishes silently is the same defect as a citation that passes.
    refs = {}
    # A clause whose code is written beside it. The register used to give one
    # code per file, and seismic_engine.dart cites chapter 8 of ECP 201 and the
    # 203 clauses in the same file: one file, two books, and a per-file key can
    # only say one of them. The code belongs to the citation, and the file's
    # line in citation-codes.txt is the default for a clause that states none.
    allow_code = {}
    if not path.exists():
        return verified, pending, workbook, printed, absent, refs, allow_code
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
            elif head.startswith("absent") or head.startswith("old edition"):
                where = absent
            elif (head.startswith("equation") or head.startswith("reference")
                  or head.startswith("not a clause")):
                where = refs
            continue
        if where is workbook:
            # A workbook number without its cell is a classification with no
            # evidence, which is the same as pending under a better name.
            number, _, cell = line.partition("|")
            workbook[number.strip()] = cell.strip()
        elif where is printed:
            printed.add(line.partition("|")[0].strip())
        elif where is refs:
            number, _, note = line.partition("|")
            refs[number.strip()] = note.strip()
        elif where is absent:
            absent.add(line.partition("|")[0].strip())
        elif where is not None:
            parts = line.split()
            if len(parts) == 2 and parts[0] in BOOKS:
                where.add(parts[1])
                allow_code[parts[1]] = parts[0]
            else:
                where.add(line)
    return verified, pending, workbook, printed, absent, refs, allow_code


# A number that looks like a clause but is not one: "p.6-80" and "printed 6-67"
# are pages of the print, and "Eq 4-71-b" is an equation, not a clause. Both
# were counted as citations, which put five numbers on the pending list that
# nobody could ever read as clauses.
PAGE = re.compile(
    r"(?:\bp\.\s*|\bpp\.\s*|\bp\s+|\bprinted\s*|\bpages?\s*|\bص\.?\s*|\bto\s*)$", re.I
)
# A table or a figure is not a clause. "Table 6-13-a, p.6-59" cites a table, and
# reading the number after the cue as a clause put a page in the register.
TABLE_REF = re.compile(r"(?:\btable|\btables|\bTab\.|جدول|جداول)\s*\(?\s*$", re.I)
ARABIC_REF = re.compile(r"(?:معادلة|معادلات|شكل|أشكال)\s*\(?\s*$")
# The head of a pair: "Eq 4-29 / 4-30", "table (4-10)/(4-11)". The first number
# is skipped by its own cue and the second was counted as a clause.
PAIR_HEAD = re.compile(
    r"(?:\bEq|\bEqs|\bequation|\btable|\btables|جدول|معادلة|شكل)\D{0,4}\d+(?:-\d+)*\s*$",
    re.I,
)
EQ = re.compile(r"-[a-z]\b")


# A figure is not a clause. "figure 6-40, p.6-96" cites a drawing, and reading
# it as a clause number made the checker call a correct citation wrong.
FIGURE = re.compile(r"\b(figure|fig\.?)\s*$", re.I)
# An equation is not a clause either. The guide cards cite them as 'Eq [6-40]'
# and 'Eq [6-41]', and reading those as clause numbers made the gate call a
# correct equation reference wrong - the same class as reading a figure.
EQUATION_REF = re.compile(r"\b(Eq|Eqs|equation|equations)\.?\s*\[?\s*$", re.I)


def _is_page_or_equation(line, m):
    before = line[max(0, m.start() - 24) : m.start()]
    if PAGE.search(before):
        return True
    if FIGURE.search(before):
        return True
    if EQUATION_REF.search(before):
        return True
    if TABLE_REF.search(before) or ARABIC_REF.search(before):
        return True
    # The second number of a pair.
    if re.search(r"[/\u060C,]\s*$", before):
        wider = line[max(0, m.start() - 60) : m.start()]
        if PAIR_HEAD.search(wider):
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


def selftest():
    """The tool's own answers, against a list whose answers are known by hand.

    Three faults in one night were all in this file and every one of them printed
    a confident number: a citation read out of the tail of a longer one, a page
    read as a clause, and a wrapped comment read as a group header that moved 139
    numbers and reported zero. A checker that counts wrong makes every number
    after it worthless, so its counts are pinned here rather than trusted.
    """
    import tempfile

    allow = """# verified
4-2-2-3
# workbook - copied from a cell
2-4-4-3-2-1 | Beams!CK8
# printed order - the print calls another clause this
6-8-4-1 | the printed number of clause 6-8-3-4
# pending - cited, not read
6-3-1-7
"""
    code = """// cl 4-2-2-3 is the punching clause
// the workbook cell Beams!CK8 prints 2-4-4-3-2-1
// 6-8-4-1 is what the print calls that clause
// 6-3-1-7 holds the slenderness limit
// and 6-3-1-7 again on the card
// clause 6-2-1-2 is a real citation and its tail is not one
// read on pages 6-64 to 6-68, and p.6-80
// Eq 4-71-b gives the cracking moment
// 9-9-9 exists nowhere
"""
    expected = {
        "read in the code": 1,
        "from a workbook cell": 1,
        "pending a reading": 1,
        "a printed-order note": 1,
        "unknown": 2,
    }
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "lib").mkdir()
        (root / "lib" / "x.dart").write_text(code)
        (root / "citations.txt").write_text(allow)
        verified, pending, workbook, printed, absent, refs, allow_code = read_allow(root / "citations.txt")
        seen, unknown = set(), set()
        for f in sorted((root / "lib").rglob("*.dart")):
            for number, _ in citations_in(f.read_text()):
                seen.add(number)
                if number not in verified | pending | set(workbook) | printed | absent:
                    unknown.add(number)
        got = {
            "read in the code": len(verified & seen),
            "from a workbook cell": len(set(workbook) & seen),
            "pending a reading": len(pending & seen),
            "a printed-order note": len(printed & seen),
            "unknown": len(unknown),
        }
        if got != expected:
            print("selftest: the tool's own counts are wrong")
            for key in expected:
                if got[key] != expected[key]:
                    print(f"  {key}: expected {expected[key]}, got {got[key]}")
            return 1
        if "2-1-2" in seen or "5-3-6" in seen or "6-68" in seen:
            print("selftest: a tail or a page was read as a clause")
            return 1
        # A clause that states its own code, in a file registered to the other
        # book. This is the case that broke the register: seismic_engine.dart is
        # 203 and cites chapter 8 of 201, and a per-file code could only say one
        # of them, so the 201 number was reported as a 203 one.
        allow2 = """# verified
201 7-1-4
6-3-1-7
"""
        with tempfile.TemporaryDirectory() as d:
            root = pathlib.Path(d)
            (root / "citations.txt").write_text(allow2)
            (verified2, pending2, _wb2, _pr2, _ab2, _rf2,
             codes2) = read_allow(root / "citations.txt")
        if codes2.get("7-1-4") != "201" or "7-1-4" not in verified2:
            print("selftest: a clause's own code was not read off the list")
            return 1
        if "6-3-1-7" in codes2:
            print("selftest: a clause with no code was given one")
            return 1
        if "201 7-1-4" in verified2:
            print("selftest: the code was left in the number")
            return 1
    # The pattern rule: a file that cites two books, and a number that matches
    # neither. This is the case that made the rule necessary - a single code per
    # file cannot describe a file that cites 203 chapters 3, 4 and 6 and 201
    # chapter 8, and the fault it hid was reported as a wrong book instead.
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d) / "codes.txt"
        p.write_text(
            "lib/two.dart 203 ^[46]-\n"
            "lib/two.dart 201 ^8-\n"
            "lib/plain.dart 203 12\n"
        )
        codes = read_codes(p)
        cases = [
            (("lib/two.dart", "6-8-2-1"), ("203", True)),
            (("lib/two.dart", "8-7-3-5-2"), ("201", True)),
            (("lib/two.dart", "3-2-1-1"), (None, True)),
            (("lib/plain.dart", "7-6-5"), ("203", True)),
            (("lib/unlisted.dart", "6-8-2-1"), (None, False)),
        ]
        for (path, number), want in cases:
            got = book_for(codes, path, number)
            if got != want:
                print(f"selftest: pattern rule wrong for {path} {number}: want {want}, got {got}")
                return 1
        # An old two-field line and an old count line both mean "every number".
        if code_key(codes, pathlib.Path("lib/plain.dart"), "9-9-9") != "203":
            print("selftest: a patternless line is not read as every number")
            return 1
        if code_key(codes, pathlib.Path("lib/two.dart"), "3-2-1-1") != "?":
            print("selftest: a number no pattern covers got a book")
            return 1
    # A page is not a clause. The base tool skipped `p.6-70` but read `p 6-70`
    # and `ص.6-70` as clauses, which put a page number in the register.
    page_cases = [
        ("see p.6-70 for the piles", []),
        ("p 6-70", []),
        ("ص.6-70", []),
        ("printed p.6-70", []),
        ("Table 6-13-a, p.6-59", []),
        ("cl 6-70", [("6-70", 1)]),
        ("clause 6-70 is the pile cap", [("6-70", 1)]),
    ]
    # An equation or a figure is not a clause, and the register says which is
    # which. "cl 6-40" is still extracted - the caller needs the number in order
    # to say it is a reference - and a bare pair with no cue at all is not a
    # citation. A number nobody registered stays unknown: the checker reports it
    # rather than guessing what it is.
    ref_cases = [
        ("cl 6-40 is the additional moment", [("6-40", 1)]),
        ("Eq [6-40] and Eq [6-41]", []),
        ("6-40 \u06486-41", []),
    ]
    for text, want in ref_cases:
        got = list(citations_in(text))
        if got != want:
            print(f"selftest: reference rule wrong for {text!r}: want {want}, got {got}")
            return 1
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d) / "citations.txt"
        p.write_text(
            "# equation or figure - not a clause\n"
            "6-40 | Eq [6-40] M_add = P_u*delta_av, printed p.6-49\n"
            "# verified\n"
            "6-3-1-7\n"
        )
        v, _pe, _wb, _pr, _ab, rf, _ac = read_allow(p)
        if "6-40" not in rf or "6-3-1-7" not in v or "6-40" in v:
            print("selftest: the references group was read as clauses, or not at all")
            return 1
    for text, want in page_cases:
        got = list(citations_in(text))
        if got != want:
            print(f"selftest: page rule wrong for {text!r}: want {want}, got {got}")
            return 1
    print("selftest: ok, the counts match the list whose answers are known by hand")
    return 0


def check_readings(path, pending):
    """A clause with a reading in the reference notes must not still be pending.

    The register saying "nobody has read this" while the readings file holds the
    page, the offset and the text is the same defect as a table that prints a
    number it did not read: the record disagrees with the evidence, and the one
    that looks like a record wins. Absence of the file is not a contradiction -
    a repository without the notes has nothing to disagree with - so it says so
    and passes, and prints the count when it does read something.
    """
    if not path.exists():
        print(f"readings: {path} is not in this tree, so nothing to cross-check")
        return []
    read = set()
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line.startswith("|") and not line.startswith("| clause"):
            cell = line.split("|")[1].strip()
            if cell:
                read.add(cell)
    stale = sorted(n for n in read if n in pending)
    print(f"readings: checked {len(read)} clause(s) against {path.name}")
    for n in stale:
        print(
            f"  READ BUT PENDING  {n} - {path.name} holds its page and its text, "
            f"and tool/citations.txt still lists it as unread"
        )
    return stale


def read_codes(path):
    """The books a file's citations belong to, each with the numbers it covers.

    One code per file cannot describe a file that cites two books:
    lib/seismic_engine.dart cites ECP 203 chapters 3, 4 and 6 and ECP 201
    chapter 8, and a single line for the file makes half its numbers wrong
    whichever book it names. A line is `path code [pattern]`, the pattern being a
    prefix the clause number must match (`^[46]-`, `^8-`, `^` for every number).
    A file may appear on several lines, one per book. The older `path code` and
    `path code count` forms are read as `^`, every number, so an old entry keeps
    working until it is given patterns.
    """
    codes = {}
    if not path.exists():
        return codes
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) >= 2 and set(parts[1].split("+")) <= BOOKS:
            pattern = "^"
            if len(parts) >= 3 and parts[2].startswith("^"):
                pattern = parts[2]
            for code in parts[1].split("+"):
                codes.setdefault(parts[0], []).append((code, pattern))
    return codes


def book_for(codes, path, number):
    """The book a clause number belongs to in this file, and whether the file is listed.

    Returns (book, listed). `listed` is False when nothing declares the file, and
    then the caller reports it. When the file is listed but no pattern matches
    the number, the book is None with `listed` True: that is the "no book matches
    this clause" fault, and it is never filled with a default.
    """
    entries = codes.get(path)
    if not entries:
        return None, False
    for code, pattern in entries:
        try:
            if re.match(pattern, number):
                return code, True
        except re.error:
            continue
    return None, True


def file_codes(codes, path):
    """Every book the file declares, whatever the patterns say."""
    return {c for c, _ in (codes.get(path) or [])}


def has_patterns(codes, path):
    """True when the file's entries use patterns rather than plain codes."""
    return any(pat != "^" for _, pat in (codes.get(path) or []))


def read_baseline(path):
    """The unread citations that were already there, and how many places cite them.

    A baseline of one total number is a wall nobody can see the shape of. One
    line per clause number is a checklist: it says which clause is owed a page,
    and how many places are waiting on it.
    """
    base = {}
    if not path.exists():
        return base
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        # code, clause, count. A row without a code is an error, not a default:
        # a default code is how 52 wind citations became concrete citations.
        if len(parts) != 3 or not parts[2].isdigit():
            continue
        base[(parts[0], parts[1])] = int(parts[2])
    return base


def code_key(codes, f, number):
    """The code a baseline entry belongs to, and never a guess.

    A number with no declared book is not ECP 203. The register was read in the
    203 print, so 203 is the register's premise, not a default for a number
    whose file nobody has read: a default code is how 52 wind citations became
    concrete citations. A file with no entry, or a number no pattern in its
    entry matches, keys as "?" and the run reports it.
    """
    if not codes:
        return "?"
    path = f.as_posix()
    if not has_patterns(codes, path):
        # No patterns: the file's entry is the whole answer, and a file that
        # declares two books keeps the "203+201" key the baseline already has.
        books = sorted(file_codes(codes, path))
        return "+".join(books) if books else "?"
    book, _listed = book_for(codes, path, number)
    return book or "?"


def compare_baseline(unknown, base, allow, codes=None):
    """What the baseline says about this run: (new, grown, vanished).

    Three failures, and each is a different mistake. A number that is not on
    the list is a citation somebody added without a reading - the thing the
    baseline exists to stop. A number cited more times than the list says is the
    same mistake, spread out. An entry that is gone from the code and not
    registered is a line deleted to make the list shorter.
    """
    counts = {}
    for f, _, number in unknown:
        key = (code_key(codes, f, number), number)
        counts[key] = counts.get(key, 0) + 1
    new = sorted(k for k in counts if k not in base)
    grown = sorted((k, base[k], c) for k, c in counts.items() if k in base and c > base[k])
    vanished = sorted(k for k in base if k not in counts and k[1] not in allow)
    return new, grown, vanished


def write_baseline(path, unknown, codes=None):
    """Add to the baseline and update it. Never rebuild it.

    This used to write the file from the citations it could see, so a run on a
    branch that cites three numbers wrote three lines and dropped every entry it
    did not happen to see: 43 entries became 6 on a real file, and 22 of them were
    other people's debt. So: new citations are added, changed counts are updated,
    an entry nothing cites any more is KEPT and reported on stdout, because
    deleting a line is a decision about someone else's debt and not a side effect
    of running a command.
    """
    old_counts, header = {}, []
    if path.exists():
        for raw in path.read_text().splitlines():
            s = raw.strip()
            if not s:
                continue
            if s.startswith("#"):
                header.append(raw)
                continue
            parts = s.split()
            if len(parts) == 3 and parts[2].isdigit():
                old_counts[(parts[0], parts[1])] = int(parts[2])
    counts = {}
    for f, _, number in unknown:
        key = (code_key(codes, f, number), number)
        counts[key] = counts.get(key, 0) + 1
    merged = dict(old_counts)
    merged.update(counts)
    added = sorted(set(counts) - set(old_counts))
    changed = sorted(k for k in counts if k in old_counts and old_counts[k] != counts[k])
    vanished = sorted(k for k in old_counts if k not in counts)
    # The file's own header wins: it carries the notes the last editor wrote there,
    # and a default header is only for a file that has none yet.
    lines = header if header else [
        "# The citations that are in the code and have not been read in the print yet.",
        "#",
        "# One line per clause number and the number of places that cite it. This is a",
        "# debt, written down so it can be paid, not a list of numbers we are happy with.",
        "# Every entry here is a citation nobody has checked against a page.",
        "#",
        "# Regenerate with: python3 tool/citecheck.py --write-baseline, which adds and",
        "# updates and never deletes: an entry it no longer sees is kept and printed.",
    ]
    lines += [f"{code} {n} {merged[(code, n)]}" for code, n in sorted(merged)]
    path.write_text("\n".join(lines) + "\n")
    print(f"baseline: {len(old_counts)} entries in, {len(added)} added, "
          f"{len(changed)} count(s) updated, {len(merged)} written")
    for code, n in added:
        print(f"  ADDED    {code} {n} {counts[(code, n)]}")
    for code, n in changed:
        print(f"  UPDATED  {code} {n} {old_counts[(code, n)]} -> {counts[(code, n)]}")
    for code, n in vanished:
        print(f"  KEPT     {code} {n} {old_counts[(code, n)]} - no longer an unknown "
              f"citation (read, registered, or gone from the code); kept, and this "
              f"line is the report")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="lib")
    ap.add_argument("--allow", default="tool/citations.txt")
    ap.add_argument("--baseline", default="tool/citation-baseline.txt")
    ap.add_argument("--codes", default="tool/citation-codes.txt")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument(
        "--list",
        metavar="FILE",
        help="write every citation that needs a reading as clause, file, line "
        "and printed page (when the clause map knows it), tab separated",
    )
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument(
        "--codes-todo",
        action="store_true",
        help="print, for every file that cites and has no entry in the codes "
        "file, the numbers it cites and the book each number is known under "
        "elsewhere: the table to fill, not a guess to copy",
    )
    args = ap.parse_args()
    if args.selftest:
        return selftest()

    (verified, pending, workbook, printed, absent, refs,
     allow_code) = read_allow(pathlib.Path(args.allow))
    allow = verified | pending | set(workbook) | printed | absent | set(refs)
    codes = read_codes(pathlib.Path(args.codes))
    # A copy of the register is the register, not a citation. citation_status
    # .dart is written from tool/citations.txt by gen_citation_status.py, and it
    # holds the numbers the register has already graded - including the four it
    # grades as "does not exist". Scanning it as citations reports the register
    # against itself.
    copies = {"lib/citation_status.dart"}
    files = sorted(
        f
        for f in pathlib.Path(args.root).rglob("*.dart")
        if f.as_posix() not in copies
    )
    bad = []
    unknown = []
    nocode = []
    wrongcode = []
    nomatch = []
    refhit = {}
    seen = set()

    def code_of(f):
        """The code a citation belongs to, or None when nothing declares one.

        Declared by file first. Otherwise it is ECP 203 when the number is in
        the register, because the register was read in the 203 print - that is
        the register's premise, not a default for a number nobody has read. A
        number in no register has no code and is reported, never assumed.
        """
        entries = codes.get(f.as_posix())
        return "+".join(c for c, _ in entries) if entries else None

    for f in files:
        text = f.read_text(encoding="utf-8")
        for number, line in citations_in(text):
            if number in refs:
                # An equation or a figure, on the register's own word. Counted
                # and printed below; never a citation, never a silent drop.
                refhit.setdefault(number, []).append(f"{f.as_posix()}:{line}")
                continue
            seen.add(number)
            listed_book, listed = book_for(codes, f.as_posix(), number)
            declared = allow_code.get(number) or listed_book
            if listed and listed_book is None and not allow_code.get(number):
                # The file declares books, and no pattern in its entries covers
                # this number. A file that cites two books needs a pattern per
                # book, and a number that matches none of them is a fault, not a
                # default: assuming one is how 52 wind citations became concrete.
                nomatch.append((f, line, number))
                continue
            if declared == "201":
                # A wind clause is never verified by the concrete register: 203's
                # 7-6-5 is a prestressing anchor plate, and matching it would
                # pass a wind citation against the wrong book.
                if number in allow:
                    if allow_code.get(number) == "201":
                        # Recorded as a 201 read: the register holds it now, so
                        # there is nothing wrong with this citation.
                        continue
                    if "201" in file_codes(codes, f.as_posix()):
                        # The register carries this number bare, which is a claim
                        # that it is 203's, while the file's own entries declare
                        # 201 for it. That is a register gap - the entry wants its
                        # book written on it - and not a fault in the citation.
                        continue
                    wrongcode.append((f, line, number))
                unknown.append((f, line, number))
                continue
            if not listed and number not in allow:
                nocode.append((f, line, number))
                continue
            if number in FORBIDDEN:
                bad.append((f, line, number))
            elif allow and number not in allow:
                unknown.append((f, line, number))

    if args.list:
        pages = {}
        pmap = pathlib.Path("tool/clause-pages-203-2025.txt")
        if pmap.exists():
            for raw in pmap.read_text().splitlines():
                parts = raw.split()
                if len(parts) >= 3 and not raw.startswith("#"):
                    pages[parts[0]] = parts[2]
        rows = ["clause\tfile\tline\tprinted_page_if_known"]
        for f, line, number in bad:
            rows.append(f"{number}\t{f.as_posix()}\t{line}\tWRONG: {FORBIDDEN[number]}")
        for f, line, number in sorted(unknown, key=lambda r: (r[2], r[0].as_posix(), r[1])):
            rows.append(f"{number}\t{f.as_posix()}\t{line}\t{pages.get(number, '')}")
        pathlib.Path(args.list).write_text("\n".join(rows) + "\n")
        print(f"list written: {len(rows) - 1} citation(s) to {args.list}")

    if args.codes_todo:
        # Which book each number is known under, from the files that already
        # declare one. A file with no entry gets its numbers and their books;
        # a number no file declares stays "?" and is a reading, not a default.
        known = {}
        for f in files:
            entries = codes.get(f.as_posix(), ())
            if not entries:
                continue
            for number, _line in citations_in(f.read_text(encoding="utf-8")):
                for code, _pat in entries:
                    known.setdefault(number, set()).add(code)
        per_file = {}
        for f, line, number in nocode:
            per_file.setdefault(f.as_posix(), set()).add(number)
        print(f"codes-todo: {len(per_file)} file(s) cite and are not in {args.codes}")
        for path in sorted(per_file):
            cells = []
            for number in sorted(per_file[path]):
                books = known.get(number) or (
                    {allow_code[number]} if number in allow_code else set()
                )
                cells.append(f"{number}={','.join(sorted(books)) if books else '?'}")
            print(f"  {path}\t{len(per_file[path])} number(s)\t" + " ".join(cells))

    print(
        f"citecheck: {len(files)} files, {len(seen)} distinct clause numbers "
        f"({len(verified & seen)} read in the code, "
        f"{len(set(workbook) & seen)} from a workbook cell, "
        f"{len(pending & seen)} pending a reading, "
        f"{len(printed & seen)} a printed-order note, "
        f"{len(absent & seen)} absent from the print or from an earlier one)"
    )
    for f, line, number in bad:
        print(f"  WRONG   {f}:{line}  {number} - {FORBIDDEN[number]}")
    for f, line, number in unknown:
        code = code_key(codes, f, number)
        where = "no book declared for this file" if code == "?" else f"ECP {code}"
        print(f"  UNREAD  {f}:{line}  {number} - {where}, on neither list in {args.allow}")
    for f, line, number in nomatch:
        print(
            f"  NO BOOK {f}:{line}  {number} - no book matches this clause: the "
            f"file's entries in {args.codes} declare "
            f"{code_of(f) or 'nothing'}, and no pattern there covers it"
        )
    for f, line, number in nocode:
        print(
            f"  NO CODE {f}:{line}  {number} - no code declares this number; "
            f"add the file to {args.codes} after reading which book it is"
        )
    for number in sorted(refhit):
        sites = refhit[number]
        note = refs[number] or "an equation or a figure, not a clause"
        where = sites[0] if len(sites) == 1 else f"{sites[0]} (+{len(sites) - 1} more)"
        print(f"  REF     {where}  {number} - {note}")
    for f, line, number in wrongcode:
        print(
            f"  WRONG BOOK {f}:{line}  {number} - this file cites ECP 201, and "
            f"the number is in the 203 register: 203's chapter 7 is detailing"
        )
    # The tool runs from apps/mobile_app; the notes live at the repository root.
    notes = (pathlib.Path(__file__).resolve().parents[3] / "docs" / "references"
             / "ecp203-readings.md")
    stale = check_readings(notes, pending)

    baseline_path = pathlib.Path(args.baseline)
    if args.write_baseline:
        write_baseline(baseline_path, unknown, codes)
        print(f"\nbaseline written: {len(unknown)} citation(s) to {baseline_path}")
        return 0 if not bad else 1
    base = read_baseline(baseline_path)
    new, grown, vanished = compare_baseline(unknown, base, allow, codes)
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
        print(
            f"\n{len(unknown)} citation(s) are on neither list, "
            f"and {len(base)} clause number(s) are on the baseline"
        )
    for code, number in new:
        print(f"  NEW     ECP {code} {number} - cited, not read, and not on the baseline")
    for (code, number), was, now in grown:
        print(f"  GREW    ECP {code} {number} - {was} place(s) on the baseline, {now} now")
    for code, number in vanished:
        print(
            f"  GONE    ECP {code} {number} - on the baseline, no longer cited, "
            f"and not registered"
        )
    if empty:
        return 1
    if nocode or wrongcode or nomatch or stale:
        return 1
    if new or grown or vanished:
        return 1
    if unknown:
        print(
            "  all of them are on the baseline: this is the debt, not a new one"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
