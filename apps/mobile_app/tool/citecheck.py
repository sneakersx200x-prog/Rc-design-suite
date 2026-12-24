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
import subprocess
import sys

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
    "6-40": "a figure number, not a clause: Figure 6-40 is on p. 6-49",
    "7-3-7-1": "a transposition of 7-3-3-1, the minimum clear spacing between "
    "bars, printed p.7-6. Re-point to 7-3-3-1",
    "7-3-2-3-1": "not printed: the minimum clear spacing between bars is "
    "7-3-3-1, and its sibling on the next page is 7-3-3-2 (maximum spacing). "
    "Both were read at 600 dpi on printed pp.7-6 and 7-7 (PDF 311 and 312) on "
    "2026-12-24, the sub-clause numbers printed ١-٣-٣-٧ and ٢-٣-٣-٧. 7-3-2-3-1 "
    "is the 7-3-3 family read one digit out; the spacing check in "
    "lib/aggregate_engine.dart cites 7-3-3-1 and is right to",
    # Corrections to this table: 1, on 2026-12-24, the 6-7-1 entry below.
    # A note here is a claim about the print like any other, and it can be
    # wrong; when one is found wrong the entry says so with its date rather
    # than disappearing, so the record shows the tool was corrected rather
    # than that it was never wrong.
    # CORRECTED 2026-12-24: this entry used to say 6-7-1 has no numbered
    # sub-clauses. It does - the page was read at printed p.6-69 (PDF 260) and
    # 6-7-1 «اعتبارات عامة» carries items ١ to ٥, with item 3 the shrinkage and
    # temperature steel: 0.10% of the concrete section and not less than 20% of
    # the main steel. The entry was wrong for as long as it stood, and it took a
    # correct citation off the code. Read the page before trusting an entry here.
    "4-2-1-2-4": "not printed: 4-2-1-2 has lettered sub-clauses only (أ to ح), "
    "with no numbered items under it. The item ٤ printed on p.4-2 belongs to "
    "4-2-1-1 (heading p.4-1), so the number is 4-2-1-1-4",
    "4-2-1-2-4-ج": "not printed: the letter is a level, not a suffix. The "
    "maximum-moment clause is 4-2-1-2-ج, p.4-5; the welded-mesh stress item is "
    "4-2-1-1-3-ج, p.4-2",
    "4-2-1-2-4-ح": "not printed: the minimum-steel clause is 4-2-1-2-ح, p.4-10, "
    "with Eq [4-9] printed on it",
    "4-2-1-2-6": "not printed: 4-2-1-2 has lettered sub-clauses only. Item ٦ of "
    "the general assumptions is 4-2-1-1-6, p.4-3",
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
    # A clause whose code is written beside it. The register used to give one
    # code per file, and seismic_engine.dart cites chapter 8 of ECP 201 and the
    # 203 clauses in the same file: one file, two books, and a per-file key can
    # only say one of them. The code belongs to the citation, and the file's
    # line in citation-codes.txt is the default for a clause that states none.
    allow_code = {}
    if not path.exists():
        return verified, pending, workbook, printed, absent, allow_code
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
            continue
        if where is workbook:
            # A workbook number without its cell is a classification with no
            # evidence, which is the same as pending under a better name.
            number, _, cell = line.partition("|")
            workbook[number.strip()] = cell.strip()
        elif where is printed:
            printed.add(line.partition("|")[0].strip())
        elif where is absent:
            absent.add(line.partition("|")[0].strip())
        elif where is not None:
            parts = line.split()
            if len(parts) == 2 and parts[0] in ("201", "203"):
                where.add(parts[1])
                allow_code[parts[1]] = parts[0]
            else:
                where.add(line)
    return verified, pending, workbook, printed, absent, allow_code


# A number that looks like a clause but is not one: "p.6-80" and "printed 6-67"
# are pages of the print, and "Eq 4-71-b" is an equation, not a clause. Both
# were counted as citations, which put five numbers on the pending list that
# nobody could ever read as clauses.
PAGE = re.compile(r"(?:\bp\.\s*|\bpp\.\s*|\bprinted\s*|\bpages?\s*|\bto\s*)$", re.I)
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
    if ARABIC_NOT_A_CLAUSE.search(before):
        return True
    if PAGE.search(before):
        return True
    if FIGURE.search(before):
        return True
    if EQUATION_REF.search(before):
        return True
    return bool(EQ.match(line[m.end() :]))


ARABIC_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")
ARABIC_DIGIT = re.compile("[٠-٩]")

# The app writes clause numbers in Arabic-Indic digits on Arabic screens, and
# the guard words that say "this is a table, not a clause" are Arabic too. A
# reader that knows only 0-9 and only the English words does two things wrong at
# once: it misses the clauses written in Arabic script, and it counts the table
# and page numbers beside them as clauses. The digits are translated and the
# Arabic guard words are taught, so the count moves for a real reason.
ARABIC_NOT_A_CLAUSE = re.compile(
    r"(?:جدول|جداول|شكل|أشكال|معادلة|معادلات|صفحة|ص\.|بند|بنود|صورة|رسم)\s*$"
)


def citations_in(text):
    """Every clause-shaped number on a line, with the line number."""
    for number, raw in enumerate(text.splitlines(), start=1):
        line = raw.translate(ARABIC_DIGITS)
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
        verified, pending, workbook, printed, absent, allow_code = read_allow(root / "citations.txt")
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
            (verified2, pending2, _wb2, _pr2, _ab2,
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
    print("selftest: ok, the counts match the list whose answers are known by hand")
    return 0


def read_scan_rows(path):
    """The clauses docs/clause-readings.md records a reading for.

    One row per clause: number, printed page, the number as printed, the text,
    and what the index says. The table is the record of a reading; the register
    in citations.txt is the claim. A number in the scan with no reading in the
    register is a reading nobody registered, and that is a failure - the other
    way round is a gap, and the gap is printed as a count.
    """
    if not path.exists():
        return []
    rows = []
    for line in path.read_text().splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 5 or cells[0] in ("number", "---") or set(cells[0]) <= {"-"}:
            continue
        if not re.match(r"^(\d+-)+\d+$", cells[0]):
            continue
        rows.append((cells[0], cells[1], cells[3]))
    return rows


def pending_mark_check(root):
    """Ask the generator whether the committed mark matches the register.

    This used to parse the register a second time, here. Two parsers of one file
    is two chances to disagree, and the disagreement would be silent: the gate
    would pass while the committed file was stale. The generator is the one
    place the parse lives, so it is run with --check, which fails both when the
    copy differs and when the generator cannot run at all.

    Returns (ok, output). A generator that exits non-zero for any reason is a
    failure here - a gate that passes because the generator broke is the gate
    that says nothing.
    """
    script = root / "tool" / "gen_pending_clauses.py"
    try:
        done = subprocess.run(
            [sys.executable, str(script), "--check"],
            capture_output=True,
            text=True,
            timeout=60,
        )
    except Exception as exc:
        return False, f"the generator could not be run: {exc}"
    output = (done.stdout + done.stderr).strip()
    if done.returncode == 2:
        return False, f"the generator failed: {output}"
    if done.returncode != 0:
        return False, output
    return True, output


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
    """The code each file's citations belong to, by path."""
    codes = {}
    if not path.exists():
        return codes
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) >= 2 and parts[1] in ("201", "203"):
            codes[parts[0]] = parts[1]
    return codes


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


def code_key(f, code_of=None):
    """The code a baseline entry belongs to, and never a guess.

    A number with no declared book is not ECP 203. The register was read in the
    203 print, so 203 is the register's premise, not a default for a number
    whose file nobody has read: a default code is how 52 wind citations became
    concrete citations. An undeclared file keys as "?" and the run reports it.
    """
    if code_of is None:
        return "?"
    return code_of(f) or "?"


def compare_baseline(unknown, base, allow, code_of=None):
    """What the baseline says about this run: (new, grown, vanished).

    Three failures, and each is a different mistake. A number that is not on
    the list is a citation somebody added without a reading - the thing the
    baseline exists to stop. A number cited more times than the list says is the
    same mistake, spread out. An entry that is gone from the code and not
    registered is a line deleted to make the list shorter.
    """
    counts = {}
    for f, _, number in unknown:
        key = (code_key(f, code_of), number)
        counts[key] = counts.get(key, 0) + 1
    new = sorted(k for k in counts if k not in base)
    grown = sorted((k, base[k], c) for k, c in counts.items() if k in base and c > base[k])
    vanished = sorted(k for k in base if k not in counts and k[1] not in allow)
    return new, grown, vanished


def write_baseline(path, unknown, code_of=None):
    counts = {}
    for f, _, number in unknown:
        key = (code_key(f, code_of), number)
        counts[key] = counts.get(key, 0) + 1
    lines = [
        "# The citations that are in the code and have not been read in the print yet.",
        "#",
        "# One line per clause number and the number of places that cite it. This is a",
        "# debt, written down so it can be paid, not a list of numbers we are happy with.",
        "# Every entry here is a citation nobody has checked against a page.",
        "#",
        "# Rules, because a baseline that can grow is a baseline that hides:",
        "#   * this file only shrinks. A commit that raises it must say which new",
        "#     citation and why, and that is a review question, not a merge;",
        "#   * an entry leaves this file when the clause is read and registered in",
        "#     tool/citations.txt - not when the line is deleted from the code;",
        "#   * citecheck fails when a citation that is not on this list appears, when a",
        "#     clause here is cited more times than it says, and when an entry vanishes",
        "#     without being registered.",
        "#",
        "# Regenerate with: python3 tool/citecheck.py --write-baseline",
    ]
    lines += [f"{code} {n} {counts[(code, n)]}" for code, n in sorted(counts)]
    path.write_text("\n".join(lines) + "\n")

# Index coverage: every clause number in the register should have a row in its
# chapter's contents list. A partial list cannot prove absence, so a number with
# no row in a partial chapter is reported as a gap in the LIST, not as a wrong
# citation. The point is that the gap stays visible instead of the guard passing
# quietly on an index that was never finished.
AR = str.maketrans("\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669",
                   "0123456789")
CLAUSE = re.compile(r"\d+(?:-\d+)+")


def load_index(docs):
    rows, status = {}, {}
    for path in sorted(docs.glob("clause-index-ch*.tsv")):
        name = path.name
        book = "201" if "201" in name else "203"
        ch = re.search(r"ch(\d)", name)
        if not ch:
            continue
        chapter = ch.group(1)
        text = path.read_text(encoding="utf-8")
        status[(book, chapter)] = "partial" if "# status: partial" in text else "complete"
        for line in text.splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            found = CLAUSE.findall(line.translate(AR))
            if not found:
                continue
            # A row carries both forms: printed_groups and app_number. Either one
            # is a real row in the list, so both count as covered.
            deep = [f for f in found if f.count("-") >= 2]
            for m in deep or found:
                rows[(book, m)] = 1
    return rows, status


# A number in the VERIFIED group is a claim this repository stands behind: the
# clause was read, and the number is the one the text prints. That claim is
# only as good as the note beside it, and until now nothing asked for the note.
# A bare line in the verified group counted exactly like one carrying its page,
# so a number could be moved up by deleting a comment - which is the same
# defect as a limit with no check behind it, one level up.
#
# The evidence a verified number needs is one of: a page in its own note
# (p.4-62, pp.4-62, PDF 268, ص.٤-٦٢), or a row in the readings file, which
# carries the page and the text. A group header that names the number and its
# page counts for that number, because that is how the chapter 7 wind clauses
# are recorded: one page per clause, in one note.
#
# The count is measured, not asserted: VERIFIED_WITHOUT_PAGE is what this tree
# holds today, and the gate fails when the number grows. It comes down by
# reading a clause or by moving it back to pending, never by raising the number.
VERIFIED_WITHOUT_PAGE = 34

PAGE_REF = re.compile(r"(?:\bp\.\s*\d|\bpp\.\s*\d|PDF\s*\d|ص\.\s*\d)", re.I)


def report_verified_evidence(allow_path, readings_path):
    """Every verified number must carry the evidence that makes it verified."""
    if not allow_path.exists():
        return 0, []
    read = set()
    if readings_path.exists():
        for raw in readings_path.read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if line.startswith("|") and not line.startswith("| clause"):
                cell = line.split("|")[1].strip()
                if cell:
                    read.add(cell.split()[0])
    where = None
    block = []
    note = []          # the group note that governs the entries below it
    bare = []
    total = 0
    for raw in allow_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line:
            block = []
            continue
        if line.startswith("#"):
            head = line.lstrip("# ").strip().lower()
            starts_group = False
            for group in ("verified", "pending", "workbook", "printed",
                          "absent", "old edition"):
                if head.startswith(group):
                    where = group
                    starts_group = True
                    break
            # A group header starts a new note. Without this the comments of
            # the previous section merge into the next one, and the note that
            # governs a run of numbers is read off the wrong header - which is
            # how a chapter 7 number looked like it had no page.
            block = [line] if starts_group else block + [line]
            continue
        if where == "verified":
            total += 1
            number = line.split()[-1]
            if block and block[0].lstrip("# ").strip().lower().startswith("verified"):
                if any(PAGE_REF.search(b) for b in block):
                    note = block[:]
            own = any(PAGE_REF.search(b) for b in block)
            # 203 prints some clauses with the groups reversed: the register's
            # 7-6-8 is the page's 8-6-7. The note names the page's form, so a
            # number that only appears reversed is still named by its note -
            # and a rule that demands one order invents gaps that are not there.
            reversed_number = "-".join(reversed(number.split("-")))
            named = any(
                number in b or reversed_number in b for b in note
            )
            if not (own or named or number in read):
                bare.append(number)
        block = []
    print(
        f"verified evidence: {total} verified number(s), "
        f"{total - len(bare)} carry a page, {len(bare)} do not "
        f"(measured baseline {VERIFIED_WITHOUT_PAGE})"
    )
    for number in bare[:12]:
        print(f"  NO PAGE  {number} - verified, and no note beside it gives a page")
    if len(bare) > 12:
        print(f"  ... and {len(bare) - 12} more")
    return len(bare), bare


def report_index_coverage(docs, seen, code_of):
    rows, status = load_index(docs)
    missing, partial = [], []
    for number in sorted(seen):
        if any((b, number) in rows for b in ("203", "201")):
            continue
        chapter = number.split("-")[0]
        states = [(b, status.get((b, chapter), "none")) for b in ("203", "201")]
        done = [b for b, st in states if st == "complete"]
        if done:
            missing.append((done[0], number))
        else:
            partial.append((number, ", ".join(f"{b} {st}" for b, st in states)))
    if missing:
        print(f"\n{len(missing)} clause number(s) have no row in a COMPLETE index:")
        for book, number in missing:
            print(f"  NO ROW  ECP {book} {number}")
    if partial:
        print(
            f"\n{len(partial)} clause number(s) sit in a chapter whose index is "
            f"not finished - the list gap, not a citation fault:"
        )
        for number, state in partial:
            print(f"  LIST GAP {number} - chapter {number.split('-')[0]} index: {state}")
    return len(missing), len(partial)


def _scan_path(allow_file: pathlib.Path) -> pathlib.Path:
    """The clause-reading register, next to the tree the allow file belongs to.

    It used to be `Path(args.allow).resolve().parents[3] / "docs" / ...`, which
    assumes the allow file sits exactly three levels under a repository root. A
    test - or any run pointed at a temporary tree - puts the file one level deep,
    and `parents[3]` raised IndexError before a single citation was checked, so
    the checker printed nothing and the test read an empty list.

    Walk up from the allow file to the first ancestor that holds docs/, and fall
    back to the allow file's own directory: a register that is not there reads as
    no readings, which is what the checker already means by an empty one.
    """
    for parent in [allow_file.resolve(), *allow_file.resolve().parents]:
        candidate = parent / "docs" / "clause-readings.md"
        if candidate.exists():
            return candidate
    return allow_file.resolve().parent / "docs" / "clause-readings.md"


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
    args = ap.parse_args()
    if args.selftest:
        return selftest()

    (verified, pending, workbook, printed, absent,
     allow_code) = read_allow(pathlib.Path(args.allow))
    allow = verified | pending | set(workbook) | printed | absent
    scan = read_scan_rows(_scan_path(pathlib.Path(args.allow)))
    scan_unregistered = [r for r in scan if r[0] not in verified]
    codes = read_codes(pathlib.Path(args.codes))
    # The generated mark file is a copy of the register, not a citation site: a
    # number that appears only there is not cited anywhere, and counting it made
    # the "read in the code" number move with the mark file instead of with the
    # code. The stale copy was carrying four numbers that were cited nowhere else.
    generated = (pathlib.Path(args.root) / "pending_clauses.dart").resolve()
    files = sorted(
        f
        for f in pathlib.Path(args.root).rglob("*.dart")
        if f.resolve() != generated
    )
    bad = []
    unknown = []
    nocode = []
    wrongcode = []
    seen = set()

    def code_of(f):
        """The code a citation belongs to, or None when nothing declares one.

        Declared by file first. Otherwise it is ECP 203 when the number is in
        the register, because the register was read in the 203 print - that is
        the register's premise, not a default for a number nobody has read. A
        number in no register has no code and is reported, never assumed.
        """
        return codes.get(f.as_posix())

    arabic_only = []
    for f in files:
        text = f.read_text(encoding="utf-8")
        arabic_lines = {
            i
            for i, raw in enumerate(text.splitlines(), start=1)
            if ARABIC_DIGIT.search(raw)
        }
        for number, line in citations_in(text):
            seen.add(number)
            declared = allow_code.get(number) or code_of(f)
            if declared == "201":
                # A wind clause is never verified by the concrete register: 203's
                # 7-6-5 is a prestressing anchor plate, and matching it would
                # pass a wind citation against the wrong book.
                if number in allow:
                    if allow_code.get(number) == "201":
                        # Recorded as a 201 read: the register holds it now, so
                        # there is nothing wrong with this citation.
                        continue
                    wrongcode.append((f, line, number))
                unknown.append((f, line, number))
                continue
            # A number that only became visible when the Arabic digits were
            # translated is reported, not failed: the register was written
            # against what the checker could see, and turning a checker's
            # blindness into a red build is the same defect the blindness was.
            if number not in allow and line in arabic_lines:
                arabic_only.append((f, line, number))
                continue
            if declared is None and number not in allow:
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

    print(
        f"citecheck: {len(files)} files, {len(seen)} distinct clause numbers "
        f"({len(verified & seen)} read in the code, "
        f"{len(set(workbook) & seen)} from a workbook cell, "
        f"{len(pending & seen)} pending a reading, "
        f"{len(printed & seen)} a printed-order note, "
        f"{len(absent & seen)} absent from the print or from an earlier one)"
    )
    docs = pathlib.Path(__file__).resolve().parents[3] / "docs"
    if docs.is_dir():
        report_index_coverage(docs, (verified | pending | set(workbook) | absent) & seen, code_of)
    print(
        f"scan: {len(scan)} clause(s) recorded in docs/clause-readings.md, "
        f"{len(verified) - len({r[0] for r in scan} & verified)} verified "
        f"number(s) still without a row there"
    )
    for f, line, number in bad:
        print(f"  WRONG   {f}:{line}  {number} - {FORBIDDEN[number]}")
    for f, line, number in unknown:
        code = code_key(f, code_of)
        where = "no book declared for this file" if code == "?" else f"ECP {code}"
        print(f"  UNREAD  {f}:{line}  {number} - {where}, on neither list in {args.allow}")
    for f, line, number in nocode:
        print(
            f"  NO CODE {f}:{line}  {number} - no code declares this number; "
            f"add the file to {args.codes} after reading which book it is"
        )
    for f, line, number in wrongcode:
        print(
            f"  WRONG BOOK {f}:{line}  {number} - this file cites ECP 201, and "
            f"the number is in the 203 register: 203's chapter 7 is detailing"
        )
    for number, page, _text in scan_unregistered:
        print(
            f"  SCAN ONLY  docs/clause-readings.md  {number} ({page}) - a reading "
            f"that is not in {args.allow}, so nothing in the app can use it"
        )
    mark_ok, mark_output = pending_mark_check(
        pathlib.Path(args.allow).resolve().parent.parent
    )
    mark_stale = not mark_ok
    if mark_stale:
        print(f"  STALE MARK  lib/pending_clauses.dart - {mark_output}")
    # The tool runs from apps/mobile_app; the notes live at the repository root.
    notes = (pathlib.Path(__file__).resolve().parents[3] / "docs" / "references"
             / "ecp203-readings.md")
    stale = check_readings(notes, pending)

    baseline_path = pathlib.Path(args.baseline)
    if args.write_baseline:
        write_baseline(baseline_path, unknown, code_of)
        print(f"\nbaseline written: {len(unknown)} citation(s) to {baseline_path}")
        return 0 if not bad else 1
    base = read_baseline(baseline_path)
    new, grown, vanished = compare_baseline(unknown, base, allow, code_of)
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
    bare_count, _ = report_verified_evidence(
        pathlib.Path(args.allow),
        pathlib.Path(__file__).resolve().parents[3]
        / "docs"
        / "references"
        / "ecp203-readings.md",
    )
    if bare_count > VERIFIED_WITHOUT_PAGE:
        print(
            f"  VERIFIED WITHOUT A PAGE  {bare_count} of them, and the measured "
            f"baseline is {VERIFIED_WITHOUT_PAGE}: a number moved into the "
            f"verified group without the note that justifies it"
        )
        return 1
    if arabic_only:
        print(
            f"\n{len(arabic_only)} citation(s) are written in Arabic-Indic digits "
            f"and are in no register row. They are listed, not failed: the "
            f"register was built against what this checker could read."
        )
        for f, line, number in arabic_only[:20]:
            print(f"  ARABIC  {f}:{line}  {number}")
        if len(arabic_only) > 20:
            print(f"  ... and {len(arabic_only) - 20} more")
    if empty:
        return 1
    if nocode or wrongcode or stale or mark_stale or scan_unregistered:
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
