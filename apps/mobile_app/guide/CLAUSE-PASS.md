# Clause pass — method

Before a guide ships, every clause number on every card is read off the printed page it cites.
The number that went wrong (٦-٢-١-٢-٣ written as ٣-٢-١-٦) did not look wrong on the card: it read
as a real clause and nothing downstream flags it, because a clause with one group missing still
looks like a clause.

## What works

Read a band of the page at 400 ppi with the page's own footer inside the same crop, so the page
number and the heading are settled in one look. One read per page.

## What does not work on this scan

Cropping the right margin and filtering to short ink runs to isolate the clause numbers. Arabic body
lines sit close enough that the run detector merges three or four lines into one block, and the
width filter then throws the clause headings away with them. Two attempts were spent on this; do not
repeat them.

## Rule for a level that does not print

If the finer level is not printed on the page, the card cites the level that is, and says in its note
that the finer split comes from the text and not from a heading. Do not invent the missing level.

## Status

- Walls: ٦-٥ (ص.٦-٥٨), ٦-٥-٢-٢ (ص.٦-٦٢), ٦-٥-٢-١-١ و٦-٥-٢-١-٢ (ص.٦-٥٨ و٦-٦٠), معادلة ٦-٦٥ (ص.٦-٩٢) — verified.
  Two cards cited a level that does not print (٦-٥-١-١ and ٦-٥-١-٢); corrected to ٦-٥-١ and dropped.
  Still to verify: ٦-٨-٣-٣, ٦-٨-٣-٥, ٦-٨-٣-٦, ٦-٨-٣-٧ (ص.٦-٩١ … ٦-٩٣).
- Beams, columns, slabs: not started.
