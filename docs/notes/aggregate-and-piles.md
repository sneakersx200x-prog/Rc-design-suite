# Aggregate size, aggregate type, and the pile module

Where each number on the aggregate screen and the geotech screen comes from, and
where the print is silent. Read this before changing either module.

## The code has no nominal size list

The aggregate clause (heading «الركام» → «اشتراطات استخدام الركام», ص.٢-٣) does
not print a list of nominal sizes. It hands grading to the Egyptian standard
م.ق.م ١١٠٩ and to tables ٢-١ to ٢-٤-ب, and those tables carry mechanical and
chemical properties, not size grades. The chapter was swept page by page -
aggregate ص.٢-٣ to ٢-٧, mix design ص.٢-٤٢ to ٢-٤٦ - and the annexes hold no size
table either.

So the size is the user's input, and the app ships no default grade. The value
it opens on, 20 mm, is his workbook's own input cell, not a code value, and the
field says so.

## The limits the print does carry

| Limit | Value | Source |
| --- | --- | --- |
| Reinforced concrete | ≤ 38 mm | ص.٢-٣ |
| Prestressed concrete | ≤ 25 mm | ص.٢-٣ |
| Smallest formwork dimension | ≤ 1/5 | ص.٢-٣ |
| Slab thickness | ≤ 1/3 | ص.٢-٣ |
| Clear spacing between bars | ≤ 3/4 | ص.٢-٣ |
| Clear spacing, minimum | ≥ «مرة ونصف» the largest size, and ≥ the bar diameter | بند 7-3-3-1، ص.٧-٦ |

### The 3/4 misprint

The print writes the clear-spacing fraction as «٣/٤ (ثلثي)». The two do not
agree: ٣/٤ is ثلاثة أرباع (0.75) and «ثلثي» is two thirds (0.67). The app uses
0.75 - the fraction the clause prints as a numeral, and the value consistent
with the rest of the clause, where the aggregate must fit the gap with room to
spare. It is written here because an engineer reading the page will see
«ثلثي» and ask.

### a is for bundles, b is for single bars

Clause 7-3-3-1 prints the spacing in words («مرة ونصف»), not as 1.5×. Figures
٧-٢-أ and ٧-٢-ب put that dimension at **b** for single bars; **a** is the gap
between bundles, and it carries a third term:

- single bar: b ≥ max(φmax, 1.5 × D)
- bundle: a ≥ max(φe, 1.5 × D, D + 15 mm)

where D is the **nominal** maximum aggregate size, not the maximum size. The
screen's field is named for that, and the difference is stated on it: entering
the maximum size makes the spacing larger than required, which errs safe, never
small.

A bundle whose equivalent diameter φe has not been read is REVIEW, not a
verdict. The clause and its page live in one constant in `aggregate_engine.dart`
so a corrected page is corrected once.

### Cover

Table ٤-١٣ (ص.٤-٧٢), by exposure class from جدول ٤-١١: 20/20, 20/25, 25/30,
35/40 for fcu above 25 and at or below 25, and never less than the largest bar.
`codeCover` holds it; the exposure class and fcu are meant to be project inputs,
which is not wired yet.

### What a section that cannot pour does

`spacingAudit` returns the clear spacing the section leaves, the requirement,
the verdict and the moves: a smaller bar in more bars, more rows, or a wider
section, each with the width it lands on and the arithmetic behind it. Where no
move fits, it says so instead of offering a fix that does not fix.

## Where the aggregate type matters: the fire tables, and only there

| Member | Table | Page | Does the type matter? |
| --- | --- | --- | --- |
| Slab | جدول ٢-٢٥ | ص.٢-٣٩ | Yes - two rows: siliceous, against carbonate or medium weight |
| Beam | جدول ٢-٢٦ | ص.٢-٣٩ | No - the table does not separate the aggregate at all |
| Column | جدول ٢-٢٨ | ص.٢-٤١ | Yes - three rows; siliceous puts the least dimension at 300 mm at 2 h, the other two at 250 |
| Footing, pile cap, wall | - | - | No fire table applies |

Only the carbonate/medium-weight row of جدول ٢-٢٥ is transcribed in this app.
A siliceous slab therefore returns REVIEW rather than borrowing the carbonate
row: a borrowed row would be a number the print does not give for that type.

## Market name against code type

The fire tables separate carbonate, siliceous and medium weight. A buyer asks
for زلط, حجر مكسر or ركام صناعي. The screen keeps both: the market name
suggests one of the three code types and the engineer confirms it from the
quarry's own test report, because one market name comes out of more than one
rock. The suggestion is a starting point; the confirmed type is what feeds the
tables.

## Piles: no code basis, and the screen says so

ECP 203-2025 carries the structural design of foundations - moments, punching,
minimum steel - and no geotechnical clauses. Bearing capacity, settlement and
pile friction are ECP 202, which this project does not have. So:

- Every soil number is an input from the borehole report.
- The foundation recommendation is a decision procedure with a stated
  engineering basis per rule, and it prints why the other three foundations were
  not chosen.
- Pile capacity is alpha·cu in clay and K·sigma'v·tan(delta) in sand, with
  buoyant stress below the water table. Every coefficient (alpha, K, delta/phi,
  Nq, safety factor) is labelled أصل هندسي, is editable, and is replaced by the
  report's own value where it gives one.
- The screen states inside the pile section that the capacity is computed on
  declared engineering bases and not on an Egyptian code clause. That sentence
  is part of the module, not a note in a report.

The program computes; the engineer approves the numbers.

## State: what is wired and what is not

Wired, on `feat/geo-agg-2`:

- The aggregate engine and its limits, the type picker with its market-name
  suggestion, the fire-table effect per member, and the aggregate screen.
- `spacingRequirement`, `spacingFixes`, `codeCover`, `spacingAudit`,
  `beamSpacingAudit`, `footingSpacingAudit` - all in the engine and covered by
  `tool/check_spacing.dart` (21 checks) and `test/spacing_rule_test.dart`.
- The geotech engine, the borehole screen, the foundation recommendation and the
  pile capacity with its disclosure.
- Both harnesses pin their check count, so a case that stops running fails.

Functions written, tested and called by nothing in the app (each carries a
`NOT WIRED` marker in the source):

| Function | Reachable from |
| --- | --- |
| `spacingAudit` | `beamSpacingAudit`, `footingSpacingAudit` - both also unwired |
| `beamSpacingAudit` | tests only |
| `footingSpacingAudit` | tests only |
| `barsForArea` | `beamSpacingAudit` |
| `spacingFixes` | `spacingAudit`, `footingSpacingAudit` |

A function that nothing calls gives the same assurance as no function at all,
which is why they are marked rather than assumed done.

Not wired yet:

- No element's design calls the audit. The beam, column, slab, footing, pile-cap
  and stair engines still choose their steel exactly as before.
- The beam screen does not show the audit or the two moves (two rows, or a wider
  web); the footing engine does not widen itself yet.
- The exposure class and fcu are not project inputs, so `codeCover` is called by
  nothing.
- The aggregate nominal size is not read by any design engine.

The rule that decides the shape of that work: a beam's width is the user's, so a
beam that does not fit is reported with the numbers and never widened silently.
A footing's size is computed, so widening one is the calculation finishing its
own job - and it must say it did: «القاعدة اتوسّعت من ٢٫٠ × ٢٫٠ لـ٢٫٤ × ٢٫٤ عشان
المسافة الصافية».

## صفحة الطبعة: المطبوع هو المرجع

كل إشارة صفحة في الكود بترجع للرقم **المطبوع في فوتر الصفحة**، ورقم الـPDF
بيتكتب جنبه في القوس. مثال: بند المسافة الصافية `7-3-3-1` على **ص.٧-٦**
(والـPDF متسجل ٢٠٦–٢٠٧ حسب اللي قُرئ؛ خريطة الباب السابع عندنا بتحطها على ٣١١،
فالرقم ده لسه محتاج تأكيد من الفوتر).

## ملاحظة على الطبعة مش على الكود

في صفحة الركام مكتوب «٣/٤ (ثلثي)». الرقم ٣/٤ هو **ثلاثة أرباع**، والقيمة
المستخدمة **٠٫٧٥**؛ الكلمة بين القوسين غلطة مطبعية في الطبعة، ومحدش عدّل النص
المطبوع.
