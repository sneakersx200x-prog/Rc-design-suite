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
