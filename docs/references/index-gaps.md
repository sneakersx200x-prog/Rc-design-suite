# Where the clause indexes stop, and where they do not exist

One page, so the next reader does not have to find this in three files. The rule
behind every line: **a child missing from a shallow list is a gap in the list, not
a missing clause.** A number below the depth listed here needs a page read; it is
never `absent` on the strength of the list alone.

## A whole chapter with no index in this repository

- **Chapter 3.** There is no `clause-index-ch3.tsv`. Any chapter-3 citation
  (`3-2-2-6`, `3-2-1-1`, `3-5-3-…`) has to be settled on the page. `3-2-1-1` was:
  printed p.3-3 with [3-1] and [3-2]. `3-5` does not exist: the chapter ends at
  3-3 p.3-6, which the contents list does show.

## Chapter 6 (ECP 203) — partial

The list stops at the heading level under these parents. Confirmed ٢٤ ديسمبر:

| parent | children the list carries | a deeper number needs |
| --- | --- | --- |
| `6-2-1-3` | `-1` to `-5` (p.6-7 to 6-9) | a page read |
| `6-4-6` | `-1`, `-2` (p.6-50) | a page read |
| `6-7-2-3` | none (p.6-74 prints lettered items and `6-7-2-3-3`) | a page read |
| `6-9-4` | none (p.6-97 prints `6-9-4-1` and `-2` on the page) | a page read |
| `6-7-2-2` | none (p.6-69) | a page read |
| `6-5-1` | none: its items are dash-numbered ١ to ٤ on p.6-58 | a page read |

**The list also stops at 6-11-3 (p.6-104): chapter 6 has no 6-12.** That makes
`6-12-1` in the register a number from outside the chapter, not a clause: the only
place it appears in `lib/` is `column_interaction.dart:671` as «Table 6-12-1», a
table label the checker reads as a clause.

**Where the list is complete and therefore decides:** `6-2` runs `6-2-1` to
`6-2-5`, and `6-3` «الكمرات» follows at p.6-34 — a full child list with no gap, so
`6-2-7` does not exist and `6-2-7-3` is not a clause.

## Chapter 4 (ECP 203) — complete at the section level, shallow under two clauses

- `4-2-1-2` lists its children as **lettered items** أ to ح (p.4-4 to 4-10) and
  carries no numbered ones. `4-2-1-2-4` and `-6` are the app's numbers for the
  fourth (د, p.4-8) and sixth (و, p.4-9) items.
- `4-3-1-2` (p.4-63) lists no children at all.

## Chapter 8 of ECP 201 — stops early

- At `8-4-1` p.116: no `8-4-1-1` row, though the page carries its item ١.
- At `8-6-2` p.128: no child rows, so `8-6-2-2-2` is unread, not absent.

## Chapter 8 of ECP 203 is a different chapter

203's chapter 8 is quality control, not seismic. A `8-…` number must be read
against the book its file declares: `docs/clause-index-ch8.tsv` for 203,
`docs/clause-index-ch8-201.tsv` for 201. The same shape of number, two books.

## One number that is a trap, not a gap

`4-2-7-6` is what a reader gets by taking the printed «٤-٢-٧-٦» in visual order.
The clause is `6-7-2-4` p.6-72. It reaches a citation only when prose about that
mistake is read as code.

## Two numbers a reader will confuse, and only one of them is printed

`6-8-2-3-2` and `6-8-2-4` sit one digit apart and both belong to «أعمدة
الإطارات ذات المطاولية الكافية». The chapter-6 index carries `6-8-2-3-2`
(p.6-87) and the page prints it, heading and all, read at 600 dpi. `6-8-2-4`
appears in no index and on no page: 6-8-2 stops at -3 and 6-8-3 follows on
p.6-90. So a citation of `6-8-2-4` is not an index-depth gap and not a
transposition of a printed order — it is a number one level deeper than the
heading it means, and the fix is the parent number plus the item letter (ج for
the ΣM_c ≥ 1.2 ΣM_g equation). Reading the heading at 300 dpi is what produced
the phantom: the «٢» group is thin and disappears when the page is small.

## A number that belongs to another book is not a gap

`3-5-3` and `3-5-3-10` were sitting in the absent pile of the 203/201 register.
They are not 203 clauses and never were: they are **ECP 202 (2007)** ٣/٥/٣ and
٣/٥/٣/١٠, and the app keeps its own 202 register in
`apps/mobile_app/docs/number-register-ecp202.md`, with the pages read — p.20
(PDF 25) for q_all = q_ult / F.S., p.12 (PDF 15) for the settlement limits, and
table (3-16) refused on purpose because its indicative pressures are preliminary
design only. 203's chapter 3 ends at 3-3 p.3-6, so reading the number against
203 can only ever produce "absent". The open item is the book map, not the code:
`tool/citation-codes.txt` declares `footing_engine.dart` and `footing_screen.dart`
as 203 with no 202 pattern, and that is the line that should carry `^3-5-3`.

## A blank half page is not the end of a chapter

p.4-67 (PDF 147) closes with Eq [4-83], [4-84] and [4-85] and a reference to
Table (4-12), and the lower half of the page is empty. It reads like the end of
chapter 4. It is not: p.4-68 (PDF 148) still carries chapter 4's Table (4-11)
«تقسيم عناصر المنشآت حسب تعرض أسطح الشد بها للعوامل البيئية». The chapter runs on
past the blank space.

This is the same shape of trap as an unfinished contents list: the page looks
like it is telling you where something ends, and the only way to know is to read
the page after it. `4-4-7-6` therefore stays unverified, because no page at the
real end of chapter 4 has been read yet.


## An index row that the page contradicts

`docs/clause-index-ch6.tsv` carries `6-2-1-3-1` on p.6-7 with the title «عام».
The page does not agree, and the two pages either side of it settle the shape:

- p.6-6 (PDF 197) prints «٣-١-٢-٦ التسليح» — that is `6-2-1-3`, the
  reinforcement clause of solid slabs — and under it a list numbered ١, ٢, ٣…
  There is no «عام» heading and no `-1`.
- p.6-7 (PDF 198) opens with «٢-٣-١-٢-٦ البلاطات المصممة المستطيلة ذات
  الاتجاهين», which is `6-2-1-3-2`, then «٣-١-٢-٦ السمك الأدنى».

So `6-2-1-3-1` is not a printed clause: the children of `6-2-1-3` start at -2.
A citation of `6-2-1-3-1` names the parent `6-2-1-3` «التسليح» and nothing
deeper, and the index row that says otherwise is corrected here rather than
trusted. Read ٢٥ ديسمبر ٢٠٢٦ on both pages at 3x.


## Stairs: no stairs clause in the book

**الفصل ٦ مفيهوش بند سلالم، وده بالدليل مش بالغياب:** ص.٦-٣٣ (PDF 225، فوتر «٣٣-٦») آخر بند في البلاطات (٦-٢-٥-١٠ فقرات ١/٢/هـ)، وتحته على طول «٣-٦ الكمرات Beams». والفصل ٥ (ص.٥-١) = «الخرسانة سابقة الإجهاد»، والفصل ٩ (ص.٩-١) = «التنفيذ». والفهارس المفروزة (`clause-index-ch2/ch4/ch6/ch7/ch8/201-ch7`) مفيهاش كلمة «سلالم».

**الاستنتاج المسجَّل:** الكتاب مفيهوش بند سلالم؛ السلم بيتصمم كبلاطة مائلة، والبند المطبَّق هو **٦-٢-١-٢-١ فقرة ٢ (ص.٦-٤، L/30 · L/35 · L/40)**. أي استشهاد بـ`6-2-1-3-2` (بند بلاطة الاتجاهين) على سلم **غلط**، والمقامات اللي بيطبعها ٣٠/٣٥/٤٠ هي بتاعة الاتجاه الواحد.
