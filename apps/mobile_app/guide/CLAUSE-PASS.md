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
- Walls card ١٢ (القص): ٦-٨-٣-٤ و٦-٨-٣-٥ ومعادلة ٦-٦٥ — all three print on ص.٦-٩٢ (footer read in the
  same crop). αc and its three bands print on ص.٦-٩٣. The equation prints q_umax, and the card now
  says q_umax. ٦-٨-٤-٣ does not exist: ٦-٨-٣-٧ ends the ٦-٨-٣ family on ص.٦-٩٤ and ٦-٩-١ starts on ص.٦-٩٥.
- Walls card ١٣ (الغطاء): جدول ٤-١١ ص.٤-٦٨ ✓, جدول ٤-١٢ ص.٤-٦٩ ✓ (ص.٤-٦٧ is only where the text
  refers to it), جدول ٤-١٣ ص.٤-٧٢ ✓ — and the table splits عام عناصر from الحوائط والبلاطات المصمتة;
  the card's two series are the الحوائط column and match it.
- Walls card ١٧ (الكمرات الرابطة): ٦-٨-٣-٧ ص.٦-٩٣ ✓, شكل ٦-٤٤ ص.٦-٩٤ ✓, items ج و د added.
- Slabs card ٨ (القص): no shear clause prints in ٦-٢-١-٢ — the family ends at ٦-٢-١-٢-٣ التسليح.
  The check comes from ch.4: ٤-٢-٢-١-٤-أ ص.٤-٢١, and معادلة ٤-٢٩ (printed on ص.٤-٢٠, referred to from ص.٤-٢١).
- Slabs card ١١ (جدول المعاملات): ٦-٢-١-٣-٣ وجدول ٦-٧ ومعادلة ٦-٨ — all on ص.٦-٨ ✓. ص.٦-٩ sends
  live loads above ٥ ك.ن/م² to جدول ٦-٣, which is not read yet.
- Slabs card ١٣: ٦-٢-١-٢-٣ ص.٦-٦ و٦-٧ ✓, plus ٦-٢-١-٣-٦ ص.٦-٩ for two-way detailing.
- Still to verify: walls ٦-٨-٣-٣ و٦-٨-٣-٦ (ص.٦-٩١ و٦-٩٣), جدول ٦-٣.
- Beams, columns: not started. Slabs: cards ١٢ (المعصبة والمسطحة) has no clause read yet.
