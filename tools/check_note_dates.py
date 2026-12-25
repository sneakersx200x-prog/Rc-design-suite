#!/usr/bin/env python3
"""Every note in the guides that describes what the app does must carry the date
or the commit at which it was true.

A note is a claim about behaviour ("the app does not compute L_d"), and it goes
stale the moment the engine changes. Read as current state it tells the reader
the app is wrong when it is not -- which happened on 25/12/2026 with
beam_guide.dart:367: it said the footings used 2x12phi instead of L_d, the
footing engine had already been moved to development_length.dart, and the note
was believed over the code.

Rule: a behaviour note is history unless it carries a date. A note about what
the CODE says (a clause, a page, a printed number) needs no date -- the code on
paper does not change.

Exit 1 when a behaviour note has no date/commit marker, or when the count is
above the baseline recorded on the command line. The baseline may only go down:
the same shape as a translation budget. Dating the notes is a review, one
chapter at a time; the guard's job is to stop the 123rd appearing.
"""
import re
import sys
from pathlib import Path

BEHAVIOUR = re.compile(
    r"مش منفّذ|غير منفّذ|مش محسوب|لا يحسب|بيحسب|التطبيق|المحرك|الشيت|"
    r"not implemented|does not compute|the app|the engine|hard-wired|hardwired",
)
DATED = re.compile(
    r"[٠-٩]{1,2}\s*/\s*[٠-٩]{1,2}\s*/\s*[٠-٩]{4}|"   # ٢٥/١٢/٢٠٢٦
    r"\b20\d\d-\d\d-\d\d\b|"                          # 2026-12-25
    r"\b[0-9a-f]{7,40}\b",                            # a commit sha
)

def notes(path: Path):
    text = path.read_text(encoding="utf-8")
    i = 0
    while True:
        j = text.find("note: '", i)
        if j < 0:
            return
        k = j + len("note: '")
        buf = []
        while k < len(text):
            ch = text[k]
            if ch == "\\":
                buf.append(text[k:k + 2]); k += 2; continue
            if ch == "'":
                break
            buf.append(ch); k += 1
        yield text.count("\n", 0, j) + 1, "".join(buf)
        i = k

def main() -> int:
    baseline = None
    for i, arg in enumerate(sys.argv):
        if arg == "--baseline" and i + 1 < len(sys.argv):
            baseline = int(sys.argv[i + 1])
        elif arg.startswith("--baseline="):
            baseline = int(arg.split("=", 1)[1])
    root = Path(__file__).resolve().parent.parent / "apps" / "mobile_app" / "lib"
    bad = []
    for path in sorted(root.glob("*_guide.dart")):
        for line, body in notes(path):
            if BEHAVIOUR.search(body) and not DATED.search(body):
                bad.append((path.name, line, body[:90]))
    for name, line, head in bad:
        print(f"{name}:{line}: behaviour note with no date -- {head}...")
    print(f"\n{len(bad)} behaviour note(s) with no date.")
    if baseline is None:
        return 1 if bad else 0
    if len(bad) > baseline:
        print(f"baseline is {baseline}: {len(bad) - baseline} new note(s) describe "
              f"behaviour with no date. Date the note or make it a fact about the "
              f"printed code, not about the app.")
        return 1
    if len(bad) < baseline:
        print(f"below the baseline of {baseline}: lower it to {len(bad)} in "
              f".github/workflows/analyze.yml so the gain is kept.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
