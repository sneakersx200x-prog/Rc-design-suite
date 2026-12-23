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
٧-٢-أ and ٧-٢-ب (ص.٧-٧) put that dimension at **b** for single bars; **a** is
the gap between bundles. The engine applies b to a single bar and leaves a
bundle at REVIEW, because a's own rule was not read in the copy we hold.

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
