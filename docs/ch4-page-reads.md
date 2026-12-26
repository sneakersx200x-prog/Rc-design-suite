# Chapter 4: page reads (24 Dec 2026)

Source `/tmp/ecp203.pdf`. Page numbers are printed footers read on the page itself, not arithmetic.

## Offset

**p.4-1 = PDF 81, so the chapter 4 offset is +80.** Read from the footer printed on the page
itself, 900 dpi, band 0.79-0.855 of page height (the footer sits above the rule; a 0.90-1.00
crop returns blank). Fifteen footers, monotonic, no missing page and no step:

PDF 81 = 4-1 · 84 = 4-4 · 85 = 4-5 · 90 = 4-10 · 93 = 4-13 · 103 = 4-23 · 104 = 4-24 ·
105 = 4-25 · 106 = 4-26 · 110 = 4-30 · 115 = 4-35 · 120 = 4-40 · 124 = 4-44 · 125 = 4-45 ·
126 = 4-46 · 127 = 4-47.

The +79 recorded here earlier was a misread of mine, not a second offset: at 180-250 dpi «4»
reads as «3» or «2», and because the error repeated on several pages a constant offset looked
like a stepped one. Every page number in the table below was read from the footer of its own
page, so the table is unchanged; only this offset statement was wrong.

The footer prints the chapter first and the page after it: «4-47» is page 47 of chapter 4.
Arabic RTL rendering can show the two parts in the opposite visual order («47-4»); that is a
rendering of 4-47, not page 4 of chapter 47.

## What each page prints (pp.4-2 .. 4-24)
| page | printed | app number | title on the page |
|---|---|---|---|
| 4-1 | 1-4 | 4-1 | اعتبارات عامة |
| 4-1 | 2-4 | 4-2 | حالة حد المقاومة القصوى (Ultimate Strength Limit State) |
| 4-1 | 1-2-4 | 4-2-1 | حالة حد المقاومة القصوى لعزوم انحناء أو قوى لامركزية (Ultimate Strength Limit State: Flexure or Eccentric Force) |
| 4-1 | 1-1-2-4 | 4-2-1-1 | الفروض الأساسية والاعتبارات العامة |
| 4-2 | — | (4-2-1-1) | no heading: items ب, ج and figure 4-1 |
| 4-3 | — | (4-2-1-1) | no heading: items 6-8, figures 4-2, 4-3 |
| 4-4 | 2-1-2-4 | 4-2-1-2 | القطاعات المعرضة لعزوم انحناء — English title «...ed to Flexure» |
| 4-4 | أ-2-1-2-4 | 4-2-1-2-أ | القطاعات ذات تسليح شد فقط, Eq [4-1] |
| 4-5 | ب-2-1-2-4 | 4-2-1-2-ب | القطاعات ذات التسليح التوازني |
| 4-5 | ج-2-1-2-4 | 4-2-1-2-ج | أعلى قيم مسموح بها للعزوم, Eqs [4-3], [4-4], [4-5] |
| 4-6 | — | (4-2-1-2-ج) | no heading: Table 4-1 |
| 4-7 | — | (4-2-1-2-ج) | no heading: Table 4-2 and the 20% moment-redistribution conditions |
| 4-8 | د-2-1-2-4 | 4-2-1-2-د | القطاعات المستطيلة المعرضة لعزوم انحناء ذات تسليح في الشد وفي الضغط, figure 4-5, Eqs [4-6], [4-7] |
| 4-9 | هـ-2-1-2-4 | 4-2-1-2-هـ | القطاعات على شكل T و L, Eq [4-8] |
| 4-9 | و-2-1-2-4 | 4-2-1-2-و | القطاعات ذات الأشكال المختلفة عما هوارد بالبندين |
| 4-10 | ز-2-1-2-4 | 4-2-1-2-ز | القطاعات المعرضة لعزوم انحناء مزدوجة (Biaxial Bending) |
| 4-10 | ح-2-1-2-4 | 4-2-1-2-ح | الحد الأدنى لصلب التسليح في القطاعات المعرضة لعزوم انحناء, Eq [4-9] |
| 4-11 | 3-1-2-4 | 4-2-1-3 | القطاعات المعرضة لعزوم انحناء مصحوبة بأحمال ضغط محورية (Sections under Combined Flexure and Axial Compression), Eqs [4-10], [4-11], [4-12-a]..[4-12-c] |
| 4-12 | 4-1-2-4 | 4-2-1-4 | القطاعات المعرضة لأعمال شد محورية أو عزوم انحناء مصحوبة بأحمال شد محورية |
| 4-13 | 5-1-2-4 | 4-2-1-5 | القطاعات المعرضة لأحمال ضغط محورية مصحوبة بعزم انحناء مزدوجة حول محوري القطاع |
| 4-13 | 6-1-2-4 | 4-2-1-6 | الأعمدة من القطاعات المركبة |
| 4-13 | 1-6-1-2-4 | 4-2-1-6-1 | عام |
| 4-14 | 2-6-1-2-4 | 4-2-1-6-2 | القطاعات المركبة من صلب محيط لقلب خرساني, Eq [4-13] |
| 4-14 | 3-6-1-2-4 | 4-2-1-6-3 | القطاعات المركبة ذات قطاعات من صلب داخل قطاع من الخرسانة المسلحة, Eq [4-14], figures 4-7 and 4-7ب |
| 4-15 | 7-1-2-4 | 4-2-1-7 | القطاعات الخرسانية المفرغة المعرضة لعزوم انحناء مصحوبة بأحمال ضغط محورية (continues on p.4-16) |
| 4-17 | 2-2-4 | 4-2-2 | حالة حد المقاومة القصوى في القص |
| 4-17 | 1-2-2-4 | 4-2-2-1 | الكمرات |
| 4-17 | 1-1-2-2-4 | 4-2-2-1-1 | قوة القص القصوى الاعتبارية في الكمرات |
| 4-17 | 2-1-2-2-4 | 4-2-2-1-2 | مقاومة القص القصوى الاعتبارية |
| 4-18 | — | (4-2-2-1-2) | no heading: Eqs [4-25]..[4-28] and Table 4-3 |
| 4-19 | 3-1-2-2-4 | 4-2-2-1-3 | القيمة الاعتبارية لمقاومة الخرسانة القصوى لإجهاد القص, Table 4-4, Eq [4-29] |
| 4-20 | — | (4-2-2-1-3) | no heading: figure 4-9 (shear stress distribution in beams) |
| 4-21 | 4-1-2-2-4 | 4-2-2-1-4 | مقاومة صلب التسليح الجذعي القصوى الاعتبارية للقص في الكمرات, Eqs [4-30], [4-31], [4-32] |
| 4-21 | 5-1-2-2-4 | 4-2-2-1-5 | التسليح الجذعي في الكمرات |
| 4-22 | — | (4-2-2-1-5) | no heading: Eqs [4-34]..[4-38] |
| 4-23 | 6-1-2-2-4 | 4-2-2-1-6 | متطلبات عامة في اختيار وترتيب التسليح الجذعي, Eqs [4-39], [4-40], [4-41] |
| 4-24 | — | (4-2-2-1-6) | no heading: items ن, ط, ي, ك, figures 4-10, 4-11 |
| 4-25 | 7-1-2-2-4 | 4-2-2-1-7 | مناطق عدم الاستمرارية (D-Regions): item أ cites (4-1-6), item ب «الكمرات ذات الفتحات في الجدع / Beams With Web Openings» cites (4-2-1-7-1) |
| 4-25 | 2-2-2-4 | 4-2-2-2 | البلاطات والقواعد (Slabs and Footings), cites Eq (4-29) and (4-2-2-3) |
| 4-25 | 3-2-2-4 | 4-2-2-3 | القص الثاقب (Punching Shear) |
| 4-47 | 4-3-2-4 | 4-2-3-4 | إعادة توزيع عزوم اللي للمنشآت غير المحددة إستاتيكيا |

## Findings
1. **Clause 4-2-1-2 has no numbered sub-clauses: its sub-level is lettered.** Every item prints the
   parent number in reversed groups with its letter in front — «أ-٢-١-٢-٤» p.4-4, «ب-٢-١-٢-٤» and
   «ج-٢-١-٢-٤» p.4-5, «د-٢-١-٢-٤» p.4-8, «هـ-٢-١-٢-٤» and «و-٢-١-٢-٤» p.4-9, «ز-٢-١-٢-٤» and
   «ح-٢-١-٢-٤» p.4-10. Read at 400-600 dpi. The code's own body uses the same address:
   «(٤-٢-١-٢-ج)» on p.4-5, «(٤-٢-١-٢-...)» on p.4-8.
2. **Correction to this file's own earlier claim.** The first version of this table said «4-2-1-2-4
   exists on p.4-5». That was wrong, and it was read at 180 dpi: the item letter (ب, ج) was taken for
   a digit and the four-group number for a five-group one. There is no printed 4-2-1-2-4, and no
   printed 4-2-1-2-1 either — that one is «أ-٢-١-٢-٤» on p.4-4.
3. **The minimum-steel rule is under ح, not ج.** It sits on p.4-10 with Eq [4-9] (μ_min = 0.225√f_cu/f_y
   ≥ 1.1/f_y, and the 0.25% / 0.15% / 0.18% floors). ج on p.4-5 is «أعلى قيم مسموح بها للعزوم».
4. **The chapter 4 contents list does not carry the lettered level at all** — which is why the level
   looked missing rather than lettered. Every page number the list gives for pp.4-1..4-24 matched the
   footer read on the page.
5. **A reversal collision inside chapter 4.** The printed string `4-3-2-4` is clause 4-2-3-4 on
   p.4-47, and the printed string `4-2-3-4` is clause 4-3-2-4 on p.4-70 (crack-limit exemption).
   Two different clauses whose printed numbers are each other's reversal. Reading the number alone
   cannot tell them apart; the subject on the page can. Written as a rule in `clause-index-README.md`.

## Two numbering patterns in one chapter
Clause 4-2-1-2's sub-level is lettered (four groups plus a letter in front, pp.4-4..4-10), while
4-2-2-1-7 prints five plain groups «٧-١-٢-٢-٤» on p.4-25. Both patterns sit in chapter 4, and a
letter at the front of one heading is what made a lettered item look like a five-group number.

## p.4-61 read (26 Dec 2026): the three cracking equations

PDF 141, footer read on the page itself: page 61 of chapter 4. Header: chapter four, design by
the limit state method. No text layer in this scan - read from the page image at 300 dpi.

- **Eq [4-71-a]**: M_cr = f_ctr I_g / y_t, with y_t the distance from the centroid to the extreme
  tension fibre and f_ctr the cracking stress of concrete in pure bending, taken from laboratory
  tests and, as an alternative, from the equations below.
- **Eq [4-71-b]**: f_ctr = 0.6 sqrt(f_cu) N/mm2 **for f_y <= 500 N/mm2**.
- **Eq [4-71-c]**: f_ctr = 0.37 sqrt(f_cu) N/mm2 **for f_y > 500 N/mm2**.
- The effective-inertia equations 4-72-a and 4-72-b begin on the same page.

So both branches of `fctrNmm2` (`lib/slab_deflection.dart`) and the 500 that divides them are the
clause's own, printed on p.4-61 - not a figure the code chose. The crack check calls that one
function; before 26 Dec 2026 it carried a second copy of the branch inline, cited by equation
because nobody had read the page.

## p.4-65 read (26 Dec 2026): table 4-10 and Eq 4-81

PDF 145, footer read on the page: page 65 of chapter 4.

- **Table (4-10)**: the L/t ratios where deflection is not calculated, for spans up to 6 m and
  cantilevers up to 2 m - solid slabs 25/28/31/10, ribbed slabs and buried beams 20/23/24/8,
  stiff beams 12/14/16/5, across simply supported, one end continuous, both ends continuous,
  cantilever.
- **Eq [4-81] = 0.40 + f_y/700**: the coefficient the table is divided by where steel other than
  mild is used, **for f_y not exceeding 500 N/mm2**. Above 500 the clause says the deflection is
  calculated precisely instead.
- **Item هـ**: for T sections the values of (ب) are modified by a coefficient C from Fig (3-24),
  which runs 0.80 to 1.00 on the ratio of web width to flange width (b/B).

So `layout_engine`'s formula is the page's. What the page adds is the ceiling on the division and
the T-section coefficient, neither of which the engine applies - recorded in the 4-3-1 row.

## Still unread
p.4-26 onward (4-2-2-3 continues, then 4-2-2-4 قص الاحتكاك p.4-32, 4-2-2-5 الكوابيل القصيرة p.4-33).
