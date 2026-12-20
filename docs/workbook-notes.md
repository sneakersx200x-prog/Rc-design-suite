# Facts about the user's workbook that the app must not decide for itself

These are observations about his file, recorded so nobody has to rediscover them,
and so no one is tempted to make the app the authority on what his formulas mean.

## Wildcards are literal in his file

`المدخلات Inputs!K4` is `COUNTIF(K7:K130,"⚠*")`, and his workbook stores **0** for it,
while the range holds twelve cells whose text begins with `⚠`. So in his file the
pattern `⚠*` matches literal text, not "anything starting with ⚠": wildcards are
off in that document's calculation settings.

Consequence for the app: a reader that treats `*` as a wildcard disagrees with his
sheet. That is why a cell shown on screen is the value his file stored, and never a
value the app worked out. The reader parses no formula at all.

## A computed value can differ from the stored one

Cross-check of the beam screen's own output columns for row 10, app arithmetic
against his file's stored values: 13 of 14 cells agree exactly, and EG10 differs by
one clause. His file stores

    REVIEW | numerical checks OK;beam code/detailing unverified

while the app's evaluator adds a trailing clause about cover. Both are plausible
sentences; only one of them is his. The screen shows his.

## Combined Footing, Stairs and Walls (read 2026-12-20, build334)

Sheet `قاعدة مشتركة Combined Footing` (sheet27) is one footing, laid out as label in
column D and value in column C, 2,122 cells and 1,941 stored numbers:

- C4 the verdict word, D4 its label `الحكم | VERDICT — صلب: ضغط خطي`. His own sentence
  carries an em dash; it is quoted as stored, dash and all (parent, 2026-12-20).
- rows 7-14 geometry: 1500, 1500, 5000, then 500 x4, 1.4
- rows 16-24 loads and soil: 200, 20000, 20000, 30, 400, 1.5, 1.15, 24100, 25
- rows 26-35 steel and detailing: 800, 2000, 9000, 75, 16, 12, 3419, 400, 900, 300
- rows 37 onward checks, stored as the word OK
- column F holds the shared-string index of the Arabic label for each row; the Latin
  label, where there is one, sits beside it.

Sheet `السلالم Stairs` (sheet28) has real content: 395 cells, 288 stored numbers.

Sheet `الحوائط Walls` (sheet29) has no entered data. Ten rows A10:A19, columns B to M
empty, and every result column holds his placeholder `REVIEW: ادخل t و H و Lf` with
AH = 41. A Walls screen can only be engine-only until he fills it.

## Evaluator gap found 2026-12-20

Pile Cap B28 = `IFERROR(INDEX($C$252:$Z$260, MATCH($C25,$B$252:$B$260,0), 2*(ROW()-28)+1) * $C7, "")`
stores 780; the app's evaluator returns 0. Everything above it follows: F28, G28,
C64, C65, L28, M28, C66, C67 all zero, then H28 divides by zero, then C68, C71,
E196, F196 and the status C4 cannot be reached. The file is clean; this is the app's
bug. Suspect INDEX with an arithmetic column argument, or MATCH over a text column.
