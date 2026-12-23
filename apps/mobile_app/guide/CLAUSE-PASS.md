# Clause pass — method

Before a guide ships, every clause number on every card is read off the printed page it cites.
The number that went wrong (٦-٢-١-٢-٣ written as ٣-٢-١-٦) did not look wrong on the card: it read
as a real clause and nothing downstream flags it, because a clause with one group missing still
looks like a clause.

## What works

Read a band of the page at 400 ppi with the page's own footer inside the same crop, so the page
number and the heading are settled in one look. One read per page.

## Crop coordinates

Measure every crop on the page's real pixel dimensions, never on the preview image shown in the
transcript. A 600 ppi A4 page is 4961×7016; the preview is downscaled, so a fraction read off the
preview lands somewhere else on the page. Several wrong reads this session came from measuring on
the preview and re-cropping until the right band appeared.

Read a digit that decides a clause level, a table number or a limit at 1200 ppi. At 600 ppi ٥ and ٦
merge and a ٢ and a ٣ are the same blob; at 1200 the printed glyph separates. When the same digit is
printed twice on one page, read the second one too: the same glyph shape settles which digit it is.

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
- Beams: جدول ٤-١ prints on ص.٤-٦ (PDF 86) and جدول ٤-٢ on ص.٤-٧ (PDF 87) — both read with the page
  footer in the crop. Beams cards ٢ (٤-١١، ٤-١٣), ٤، ٥ (٤-١، ٤-٢)، ١٢ (٤-٢-٢-١-٦، ٤-٢-٢-١-٥)،
  ١٤، ١٦ (٧-٣-٣-٢) now read مؤكد in clause-sweep.md.
- Beams card ١٢: the stirrup floor prints as «وعلى ألا تقل الكانات عن ٥Φ٨ مم/م» above حرف ب — five Φ8 stirrups per metre. The middle glyph is a Φ (a circle with a vertical stroke running above and below it), not a zero: every zero in this print is a plain dot, as in «٠,١٥» و«٠,١٠» و«٤٠٠» و«٢٥٠» on the same page. Φ is neutral between two number runs in an RTL paragraph, so «٥Φ٨» renders visually as «٨ Φ ٥». The same mechanism prints the equation reference «(٤-٤٠)» as «(٤٠-٤)». No area, no mm², no footnote on the card: the sentence reads correctly once the Φ is a Φ. Parent confirmed the reading and is running one calibration test on how count-Φ-diameter renders elsewhere in the same print.
  on ص.٤-٢٣, with «٠٫١٠٪ للصلب ذي النتوءات عالي المقاومة» on the line above and «ب. في الكمرات التي
  يساوي أو يزيد عرض جذعها على ٤٠٠ مم» below — the neighbours read twice and both agree.
- Still to verify: walls ٦-٨-٣-٣ و٦-٨-٣-٦ (ص.٦-٩١ و٦-٩٣), جدول ٦-٣.
- Slabs card ١٢ (المعصبة والمسطحة): read and verified this run.
  - ص.٦-١٤ (PDF 205): ٦-٢-٢ البلاطات ذات الأعصاب والقوالب المفرغة + ٦-٢-٢-١ عام + شكل ٦-٤ (e ≤ ٧٠٠ مم، b ≥ ١٠٠ مم أو ⅓ العمق، t ≥ ٥٠ مم أو ١/١٠) + ٦-٢-٢-٢ الاتجاه الواحد. Prints reversed as ٢-٢-٢-٦ and ١-٢-٢-٦.
  - ص.٦-١٥ (PDF 206): ٦-٢-٢-٣ الاتجاهين + ٦-٢-٢-٤ ملاحظات عامة + جدول ٦-٢ (ب) + ٦-٢-٣ الوافل (بداية).
  - ص.٦-١٦ (PDF 207): ٦-٢-٤ الكمرات المتقاطعة + ٦-٢-٥ البلاطات المسطحة اللاكمرية يبدأ هنا (٦-٢-٥-١ عام). Prints reversed as ٤-٢-٦ و٥-٢-٦.
  - ص.٦-١٨ (PDF 209): جدول ٦-٦ الحد الأدنى لسمك البلاطات. ص.٦-١٩ (PDF 210): السقوط بالبلاطة Drop Panel.
  - Pages 203/204 (ص.٦-١٢ و٦-١٣) are still solid slab (٦-٢-١-٢-٥/٦، معادلات ٦-١١ و٦-١٢ و٦-١٣ و٦-١٤ و٦-١٥) — the ribbed section starts at PDF 205, not 203.
- Beams, columns: not started.

## walls ١٦ — ٦-٨-٣-٦ ص.٦-٩٣ (PDF 286)
Read at 450/600/1200 ppi. Heading «العناصر الإنشائية التي لا تعتبر جزءًا من النظام المقاوم للزلازل»، items أ/ب/ج as on the card.
Correction: the card cited ٦-٨-٣-٢-٢ و٦-٨-٣-٢-٢-٣ for item ج. The print reads (groups reversed) ٦-٨-٢-٢-٢ و٦-٨-٢-٢-٣ — both under ٦-٨-٢ لا ٦-٨-٣. Fixed in the note; not added as clause rows because their own pages have not been read.

## Sweep protocol (the 67 unconfirmed references)
- **Two reads per reference, both recorded.** First the page: the printed footer of the PDF page, read full width, never a narrow crop. Then the number: the clause's own printed heading or its first line of body text on that page at **1200 ppi**. A row flips to مؤكد only when both agree.
- **Record the family, not just the digits.** The ٦-٨-٣-٢-٢ error was right in digits and wrong in family, so a digit-only check would have passed it. Every confirmed row carries the family in the clause column, e.g. «٦-٤-٣ (عائلة ٦-٤ الأعمدة القصيرة)».
- **Locate at 0.46 scale, decide at 1200.** Four PDF pages at 0.46 in one image is enough to find where a heading sits and to read the footer; it is not enough to decide a digit that sets a clause level.
- Order: الحوائط ← القواعد ← الأعمدة. Walls first because the walls guide is the pattern every other element follows.
