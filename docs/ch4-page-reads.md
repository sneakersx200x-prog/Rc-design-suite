# Chapter 4, section 4-2-1: page reads (24 Dec 2026)

Source `/tmp/ecp203.pdf`. Page numbers are printed footers read on the page itself.

## Offset correction
**p.4-1 = PDF 80, so the chapter 4 offset is +79, not +80.** Verified footers: PDF 80 = 4-1,
PDF 84 = 4-5, PDF 91 = 4-12, PDF 92 = 4-13, PDF 94 = 4-15, PDF 95 = 4-16, PDF 96 = 4-17,
PDF 125 = 4-46, PDF 126 = 4-47.

## What each page prints
| page | printed | app number | title on the page |
|---|---|---|---|
| 4-1 | 1-4 | 4-1 | اعتبارات عامة |
| 4-1 | 2-4 | 4-2 | حالة حد المقاومة القصوى (Ultimate Strength Limit State) |
| 4-1 | 1-2-4 | 4-2-1 | حالة حد المقاومة القصوى لعزوم انحناء أو قوى لامركزية (Ultimate Strength Limit State: Flexure or Eccentric Force) |
| 4-1 | 1-1-2-4 | 4-2-1-1 | الفروض الأساسية والاعتبارات العامة |
| 4-5 | 4-2-1-2-4 (palindrome, printed as 4-2-1-2-4) | 4-2-1-2-4 | القطاعات ذات التسليح التوازني (items ب and ج) |
| 4-12 | 4-1-2-4 | 4-2-1-4 | القطاعات المعرضة لأعمال شد محورية أو عزوم انحناء مصحوبة بأحمال شد محورية |
| 4-13 | 5-1-2-4 | 4-2-1-5 | القطاعات المعرضة لأحمال ضغط محورية مصحوبة بعزم انحناء مزدوجة حول محوري القطاع |
| 4-13 | 6-1-2-4 | 4-2-1-6 | الأعمدة من القطاعات المركبة |
| 4-13 | 1-6-1-2-4 | 4-2-1-6-1 | عام |
| 4-15 | 7-1-2-4 | 4-2-1-7 | القطاعات الخرسانية المفرغة المعرضة لعزوم انحناء مصحوبة بأحمال ضغط محورية (continues on p.4-16) |
| 4-17 | 2-2-4 | 4-2-2 | حالة حد المقاومة القصوى في القص |
| 4-17 | 1-2-2-4 | 4-2-2-1 | الكمرات |
| 4-17 | 1-1-2-2-4 | 4-2-2-1-1 | قوة القص القصوى الاعتبارية في الكمرات |
| 4-17 | 2-1-2-2-4 | 4-2-2-1-2 | مقاومة القص القصوى الاعتبارية |
| 4-47 | 4-3-2-4 | 4-2-3-4 | إعادة توزيع عزوم اللي للمنشآت غير المحددة إستاتيكيا |

## Two findings
1. **4-2-1-2-4 exists and the contents list does not carry it.** p.4-5 prints it as a lettered
   item «ب- 4-2-1-2-4 القطاعات ذات التسليح التوازني» and then «ج- 4-2-1-2-4 أعلى قيم مسموح بها
   للعزم». Its number is a palindrome, so the reversal rule cannot tell us anything about it.
2. **A reversal collision inside chapter 4.** The printed string `4-3-2-4` is clause 4-2-3-4 on
   p.4-47, and the printed string `4-2-3-4` is clause 4-3-2-4 on p.4-70 (crack-limit exemption).
   Two different clauses whose printed numbers are each other's reversal. Reading the number
   alone cannot tell them apart; the subject on the page can.

## Still unread
p.4-2 .. p.4-4 middles, p.4-6 .. p.4-11, p.4-14, p.4-18 .. p.4-24. Their headings are taken from
the contents list and have not been checked against the page.
