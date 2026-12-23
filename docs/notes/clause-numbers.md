# Clause numbers

A number in this app is a claim about a document. `4-2-4-2-3` was cited for
punching in six places, and there is no such clause: the punching text is
`4-2-2-3`, pp. 4-25 to 4-29. The same wrong number was in the workbook. Two
artefacts carrying the same mistake are not two checks; they are one mistake
counted twice, and neither was compared with the code.

The program also contradicted itself. `lib/report/pile_cap_pdf.dart` printed
`punching 4-2-2-3` and `lib/report/footing_pdf.dart` printed `cl 4-2-2-3`, both
right, while the engines behind them cited `4-2-4-2-3`. An engineer who finds one
wrong number in a sheet stops trusting the rest of it, so a wrong citation is not
a comment: it is a defect in the document the app produces.

## The rule

A clause number is read once, against the code, before it is written anywhere -
and the reading covers every place it lands: the engine, the guide text, the
report, the workbook. Checking the same number in two places separately is how
the two got out of step.

## The guard

`apps/mobile_app/tool/citecheck.py` walks `lib/` and compares every clause number
it finds against `tool/citations.txt`, the list of numbers this app cites. It runs
in `analyze.yml` before `Analyze`.

- A number known to be wrong is refused whatever the list says.
- A number not on the list is refused too, so a new citation is a deliberate
  addition: read the clause, then add the number in the same commit.

`tool/citations.txt` is a snapshot, not a proof. It was taken on 24 December 2026
from what `lib/` already cited; each entry still needs its own reading. What the
guard buys is that the set cannot grow silently and the two known-wrong numbers
cannot come back.
