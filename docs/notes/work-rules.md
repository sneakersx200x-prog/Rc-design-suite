# Work rules

Rules that were paid for. Each one came from a mistake that had a cost, and
each one is written here rather than in a comment inside the file it was learned
in, because a rule that lives in one file is a rule the next file does not have.

## A negative verdict needs the same resolution as a positive one, or more

«The clause is not on this page» and «the print does not carry this clause» are
verdicts, and they are read exactly like a quotation: as a fact somebody can act
on. So a negative verdict is never taken from a smaller image than the one a
positive verdict would need. A page scanned at 150 dpi to find a heading is a way
to find the page, not a licence to say what is not on it. If the only look at the
page was smaller than 400 dpi, the answer is «not read», and «not read» goes in
the record as itself.

Where it came from: an inventory that said a clause was missing from a chapter,
and page-level «not on this page» calls, all taken from full pages looked at at
130–150 dpi while the quotations beside them were read from 300 dpi crops. The
day's rule was stated by the owner of the work: «الحكم بالسلب بيحتاج نفس دقة
الحكم بالإيجاب، وأعلى».

## A cut-off number is unknown, not inferred

When the print runs off the paper in the middle of a number, that number is
unknown. A rule about how a branch numbers its levels is not a reading of the
number: it can suggest a candidate, and it never fills the blank. The record says
«غير محدد — الرقم مقصوص» and stops. An expected clause sitting in a «verified»
column is worse than an empty one, because the empty one makes the reader ask and
the expected one lets them trust it.

Where it came from: the cross-reference inside 6-3-1-10 sits on the last
millimetre of PDF 230 and the scan cuts its last group. The missing letter was
filled in as «ج» from the lettered-branch rule of 4-2-1-2 — a guess wearing the
clothes of an inference. Stated by the owner of the work: «الرقم المقصوص مجهول،
مش مستنتج. مفيش هدف يتكتب من قاعدة — الهدف يتكتب من صفحة.»

## A real number on the wrong subject is worse than a number that is not there

The missing number gets caught: a reader looks it up and finds nothing. The real
number on the wrong subject reads as verified, passes every check that only asks
"is this a clause?", and applies the right rule to the wrong element. When a
citation is in doubt, name the subject or name nothing — never a plausible
neighbouring clause.

Where it came from: `walls_engine.dart` (line 224) records an old citation that
named a number the print does not carry and put it on p.6-92, which is a
shear-wall page; the rule the note described was a frame-column hoop rule. And
on the same day, `٦-٨-٢-٣-٢` was read as `6-8-2-4` — a clause the chapter does
not have — because the print's Arabic-Indic digits run right to left on the
line.

## Read a citation by its kind before judging it

A `6-x` string is not necessarily a clause. In `walls_engine.dart`, 134
occurrences resolved to 41 page references, 34 equation numbers, 11 table
numbers, 3 figure numbers, and the rest clauses. Judging them all as clauses
would have produced 89 false errors, and a report full of false errors is a
report nobody reads. Split by kind first, then judge the clauses.

## Not in the index is not wrong

An index that is still being built produces "undetermined", and undetermined is
a third state, not a synonym for wrong. Say which it is, and say what would
settle it.

## The page decides, and the page is read at 300 dpi

A clause number read off a whole page at 120 dpi is a guess with a decimal
point. Every quoted line in `docs/references/ecp203-readings.md` comes from a
crop of that line at 300 dpi or more, and every offset is measured on that
page's own footer.

## The printed number is not the evidence; the official index is

Arabic-Indic clause numbers run right to left on the line, so reversing the
groups gets a reader from the page to a candidate number. That is all the
reversal does. The number that counts is the one in the official index —
`tool/chapter4-verified.tsv`, `tool/clause-index-ch4.tsv` for chapter 4, and the
chapter 6 index while it is being built. A number that is not in the index is
**undetermined**, not deduced, and it is not reported as a correction.

Where it came from: `4-3-1-1-1` («حساب الترخيم اللحظي», p.4-60, Eq [4-70]) was
written here as 4-3-1-2-1, and `4-3-1-1-2` (p.4-62, Eq [4-73]) as 4-3-1-3-1-2,
both by reversing the printed groups and taking the result for a fact. Both
numbers are in the index and neither of the two made-up ones was.

## A page whose top carries the tail of another clause is not that clause's page

Clauses run over page breaks, so the first thing printed on a page can belong to
the clause before it. A crop of the top of the page then reads as the previous
subject, and a clause that starts lower down is missed — or worse, its page is
assigned to the clause above it. Read the page whole enough to see where each
heading sits before assigning a page to a clause, and when a page has two
subjects, say so in the reading.

Where it came from: printed 6-90 and 6-91. The top of 6-90 carries the tail of
6-8-2's definitions and the page turns to 6-8-3-1's scope lower down; 6-91 opens
with figure (6-42) and then 6-8-3-3, which went unread for a whole pass because
the top of the page read as frames.

## A citation that exists only in the notes is a notes error

Before a reversed number is reported as a code defect, grep the code for it. A
clause string that lives only in the reading record is a mistake made in the
record, and reporting it as a code fault sends the owner of the file to look for
something that was never there.

Where it came from: `4-3-1-2-1` was carried in the reading record beside
`4-3-1-1-1` as though both were in use. A scan of every `.dart` file in the app
finds it zero times; the only two files that contain it are this one and
`ecp203-readings.md`. The reversal was made in the notes.

## A function nobody calls is a defect, not unfinished work

A computed function with no caller is worse than a wrong number: the wrong
number shows up on a page and gets argued with, and the orphan waits forever
looking like work that was done. It is either wired to the path it was written
for or removed.

What "wired" means, and what it does not:

- It is called from a path a person reaches - a screen, a sheet, a verdict -
  not from a test and not from another function nobody calls.
- It prints its two numbers where the person reads them: the value and the
  limit beside it. A verdict without both numbers is not a check.
- Its input is real: the project's own values, or an input the engineer
  declares. A function fed by a constant is a demonstration, not a check.
- A missing input makes the check `notComputed` and names what is missing. It
  never becomes zero, and never a pass.

Found four times in one day, which is why this is a rule and not a note:
`jointCapacity` (seismic_engine.dart:1762) sat with tests and no caller;
`detailingOpen` and `detailingCount` were read by the page but by nothing that
decides anything; the 300 mm of 6-8-2-3-2 was printed on the column sheet with
no refusal behind it; and the beam's seismic stirrup limits were applied to a
frame whose grade was never consulted. The first is now called from
`portal_frame_engine.dart _jointChecks` on the frame path.

The test that proves a wiring is a test that fails when the condition is
removed. For `frame_joint_checks.dart` each of the four conditions was disabled
in turn - 300 to 0, 0.40 to 0, 20 phi to 0, 1.2 to 0 - and each time
`test/frame_joint_checks_test.dart` failed. A test that passes with the
condition gone is testing the shape of the code, not the check.
