# ECP 203 (2025) readings, first batch

Seven clauses the app leans on, read on the page, with the page, the offset, the
text as printed and the sha of the print. Five fields per clause and no clause
without all five.

No page images are kept in the repository: the print is a copyrighted book, the
repository is public, and a picture of a page is a copy of the book. The
quotation is the evidence, and it is checkable against anyone's own copy.

**Print.** The scan read here is `ECP203-2025-compressed-6f2d5588.pdf`, 445
pages, page images with no text layer, sha256
`322001330e316b4caf0adf09b9f7bf982b8e13e37f5956961f548957b4a8ec84`.

**A footer read in the wrong direction invents a hole in the book.** The printed
page number has two groups, the chapter and the page, and Arabic renders them in
either visual order: «٤٢-٢» is page 42 of chapter 2, and read left to right it
is 2-24. On 26 Dec 2026 that read turned PDF 70 from p.2-42 into p.2-24 and made
pp.2-25 to 2-42 look absent from the scan - a hole in the print that was not
there, reported to the parent and withdrawn the same hour once PDF 67 and 69
were opened. **Read the footer against the contents of the page, not against the
neighbouring page's number**: the chapter title at the head of the page says
which chapter the second group belongs to, and a page that names جدول 2-28 in
its body is in chapter two whatever the footer looks like.

**An attribution written from memory reads exactly like one read from the
page.** Three rows in this file carried a clause number nobody had opened, and
each one read as though it had been checked:

- the 2.5 % of 6-5-1 item 3 was recorded as a percentage of the vertical loads,
  and it is a horizontal design force - the condition that lets a building be
  called laterally restrained at all (p.6-58, read 26 Dec 2026);
- 6-3-1-10 was recorded as the flange-third rule, and it is one sentence
  referring the main steel ratio to 4-2-1-2 (ج) - the flange rule printed on
  that page is 6-3-1-9 item 2, 0.30 % transverse steel at 200 mm (p.6-39, read
  26 Dec 2026);
- the fire period was read from the project with a default of two hours, so a
  building whose period nobody had entered was checked against the two-hour row
  of its table (fixed 26 Dec 2026: the period is nullable and every fire row
  says when it is absent).

A wrong clause number still produces a plausible number, which is why none of
the three failed loudly. Read the page before the row, every time.

**Where the fire-cover numbers come from.** The three tables below were read off this print on
26 Dec 2026 and are the first pages behind 25 mm slab, 30 mm beam and 40 mm column. Before
that, those figures were transcribed and cited by page but nobody had opened the pages in this
copy; the reading confirmed all three.

**The cover tables, read on the page (26 Dec 2026).** PDF 67 prints 2-39 and
PDF 69 prints 2-41, offset +28 across chapter two's tables; the footer's two
groups can render in either visual order, which is how a first pass read
2-42 as 2-24 and made a present range look absent. The three tables:

- **جدول 2-25 (slab, p.2-39)** - cover at 1 / 1.5 / 2 / 3 / 4 h, for a slab not
  thinner than 100 mm: reinforced siliceous 20/25/**30**/40/50; reinforced
  carbonate or medium weight 20/20/**25**/30/40; prestressed siliceous
  30/40/45/60/75; prestressed carbonate or medium weight 25/35/40/50/65.
- **جدول 2-26 (beam, p.2-39)** - cover by beam width and period. Continuous:
  120 mm takes 25 at 1 and 1.5 h and a dash at 2 h; 180 takes 25/25/**30**;
  250 and over takes 25/25/**30**/40/50. Simply supported: 120 takes 25 at 1 h
  and nothing above; 180 takes 25/25 and a dash at 2 h; 250 and over takes
  25/25/**30**/45/60.
- **جدول 2-28 (column, p.2-41)** - least column dimension and cover, by
  aggregate and period. Cover, all aggregates: 20/25/35/**40**/45/50 at
  0.5/1/1.5/2/3/4 h. Least dimension at 2 h: carbonate 250, siliceous 300,
  medium weight 250; at 3 h 300/400/300; at 4 h 400/450/400.

So the app's own figures are the page's: slab 25 at 2 h (30 siliceous), beam 30
at 2 h with the 120 mm width a dash, column 40 at 2 h, column least dimension
250 carbonate and 300 siliceous. The medium-weight row is printed too - 250 at
2 h, the same as carbonate - which the aggregate engine had been calling
unread.

**How a reading is taken.** Every line quoted in this file is read from a crop of
that line at 300 dpi or more, and the crop is looked at before the words are
written down. A full-page image is a way to find the page, not a way to read it:
at 120 dpi «الجذع» and «الجناح» are the same shape, and the difference between
them is a beam designed on its web or on its flange. That mistake was made in
this file on 4-2-1-2-ج and caught only when the line was cropped at 600 dpi.

**The offset is not constant in this scan.** Measured on the footers:
PDF 105 = printed 4-25 (+80), 140 = 4-60 (+80), 142 = 4-62 (+80), 146 = 4-66
(+80), 272 = 6-81 (+191), 279 = 6-86 (+193), 280 = 6-87 (+193). The jump between
chapter 4 and chapter 6 is not a formula; each row below carries the offset of
its own page.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 2-3-2-3-1 | 2-23 | 51 | +28 |
| 4-2-2-3 | 4-25 | 105 | +80 |
| 4-3-1 | 4-60 | 140 | +80 |
| 4-3-1-1-2 | 4-62 | 142 | +80 |
| 4-3-1-3-2 | 4-66 | 146 | +80 |
| 6-8-2-1 | 6-81 | 272 | +191 |
| 6-8-2-3 | 6-86 | 279 | +193 |
| 6-8-2-3-2 | 6-87 | 280 | +193 |

## 4-2-2-3, printed 4-25, PDF 105

Heading as printed: «٤-٢-٢-٣ القص الثاقب / Punching Shear», and its item 1:

> يتم مقاومة القص الثاقب في البلاطات والقواعد وفقا لما يلي:
> أ. بواسطة الخرسانة فقط وبدون مشاركة من صلب التسليح. وينطبق هذا البند على جميع أنواع
> البلاطات المصمطة والبلاطات المسطحة ذات السمك أقل من ٢٥٠ مم عند القطاع الحر في القص الثاقب.

## 4-3-1, printed 4-60, PDF 140

**A correction, recorded and not overwritten.** This reading was first titled
`4-3-1-3`, one level deeper than the page. Printed 4-60 carries, in order,
«٣-٤ حالات حدود التشغيل» (4-3), «١-٣-٤ حالات حدود التشكل والترخيم» (4-3-1),
then 4-3-1-1, 4-3-1-2 and «١-٢-١-٣-٤ حساب الترخيم اللحظي» (4-3-1-2-1) with
Eq [4-70]. Three digit groups is 4-3-1: 4-3-1-2-1 on the same page prints five,
so the groups are complete and nothing is dropped. 4-3-1-3 is a real clause —
item ب of 4-3-1 sends the calculation to 4-3-1-3-1 — but it is not this page.

Heading as printed: «٤-٣-١ حالات حدود التشكل والترخيم (سهم الانحناء) / Deformation
and Deflection Limit States», opening:

> يجب أن تكون العناصر الإنشائية ذات خصائص جساءة كافية لمنع الترخيم والتشكلات التي تؤثر
> بالسلب على مظهر وكفاءة المنشأ أو تحد من صلاحية استخدامه، أو تؤثر بالسلب على العناصر
> غير الإنشائية كالأرضيات والفواصل.

and item د on the same page:

> يجب ألا يقل السمك الأدنى للبلاطات المصمطة ذات الاتجاه الواحد عن القيم المعطاة في البند
> (٦-٢-١-٢-١) وللبلاطات المصمطة ذات الاتجاهين عن القيم المعطاة في البند (٦-٢-١-٣-١)
> وللبلاطات المسطحة اللاكمرية عن القيم المعطاة في البند (٦-٢-٥-٢).

The same page carries 4-3-1-1-1 «حساب الترخيم اللحظي / Immediate Deflection» with
eq [4-70] for I_e.

## 4-3-1-1-2, printed 4-62, PDF 142

**The number comes from the official index, not from the page's digits.** This
reading first titled it `4-3-1-3-1-2`, decoded by reversing the printed groups.
The chapter 4 index gives 4-3-1-1-2 for «زيادة مقدار الترخيم مع الزمن» on p.4-62
with Eq [4-73], and 4-3-1-3 for «نسبة البحر الخالص إلى العمق» on p.4-64 — a
different clause. Reversal gets a reader to the index; it is not the law, and a
number that is not in the index is undetermined, not deduced.

Heading as printed: «٤-٣-١-١-٢ زيادة مقدار الترخيم مع الزمن / Long-term
Deflection», and its equation is **[4-73]**:

> α = ξ / (1 + 50 ρ′)

with ξ = 2.00 after five years or more, 1.40 after 12 months, 1.20 after six
months and 1.00 after three months, figure (4-31) for the relationship, and the
note that using steel with a working stress above 420 N/mm² obliges a check on
the long-term deflection, especially where the working stress exceeds 200 N/mm².

**This is the correction to the register's note.** The register attached [4-73]
to 4-3-1-3-2. [4-73] belongs to 4-3-1-3-1-2 on p.4-62; 4-3-1-3-2 is a different
sub-clause two pages later.

## 4-3-1-3-2, printed 4-66, PDF 146

Heading as printed: «٤-٣-١-٣-٢ حالة البلاطات ذات الاتجاهين المرتكزة على كمرات
جاسئة», opening:

> يمكن الاستغناء عن حساب الترخيم للبلاطات ذات الاتجاهين في المباني العادية ذات البحور
> أقل من ٦ متر والمعرضة لأحمال منتظمة وغير ثقيلة ولا يزيد الحمل الحي بها عن ٥ كن/م²
> والمتصلة بها عناصر غير إنشائية لا تتأثر بالترخيم إذا لم يقل سمك البلاطة عن ١٠٠ مم أو
> القيمة المطاة في المعادلة (٤-٨٢) أيهما أكبر على أن يتم استيفاء الاشتراطات الخاصة
> بالبلاطات وجساءة الكمرات بالبندين ٦-٢-١-١-٢-١ و٦-٢-١-٣-١.

with eq [4-82]:

> t = a (0.85 + f_y/1600) / (15 + (b/a) + 10 β_p)

where a is the shorter side of the slab, b the longer side, β_p the ratio of the
continuous edges to the total perimeter, and f_y the steel's yield stress in
N/mm².

## 6-8-2-1, printed 6-81, PDF 272

Heading as printed: «٦-٨-٢ اشتراطات الإطارات المقاومة للزلازل», then
«٦-٨-٢-١ عام»:

> يشترط في الإطارات المقاومة للزلازل أن تحقق عناصرها ما يلي:
> أ. ألا تزيد المسافة بين محور الكمرة ومنتصف قطاع العمود في المسقط الأفقي على ربع بعد
> العمود مقاساً في الاتجاه العمودي على محور الكمرة كما هو موضح بشكل (٦-٣٥).
> ب. ألا يزيد عرض الكمرة على الأقل من: عرض العمود ÷ عمق الكمرة، وضعف عرض العمود.
>
> تنقسم الإطارات المقاومة للزلازل إلى إطارات ذات مطاولية محدودة وإطارات ذات مطاولية
> كافية طبقاً للاشتراطات الواردة في كل من البند ٦-٨-٢-٢ الخاص بالإطارات ذات المطاولية
> المحدودة والبند ٦-٨-٢-٣ الخاص بالإطارات ذات المطاولية الكافية ويتم تحديد معامل تعديل
> ردود الأفعال (R) لكل منها طبقاً للكود المصري لحساب الأحمال على المنشآت (كود رقم ٢٠١
> وتعديلاته).
>
> في حالة عدم الالتزام بالاشتراطات الواردة بالبند ٦-٨-٢-٢ الخاص بالاشتراطات المطلوبة
> المحدودة يتم حساب أحمال الزلازل للإطار باستخدام ٨٥٪ من قيمة معامل تعديل ردود الأفعال
> (R) الخاص بالإطارات المقاومة للزلازل ذات المطاولية المحدودة والوارد بالكود المصري
> لحساب الأحمال والقوى في الأعمال الإنشائية وأعمال المباني (كود ٢٠١) …

This is the clause behind the 0.85 R discount: a frame that meets neither set of
rules takes 85 % of the limited-ductility R, and the R itself comes from 201.

## 6-8-2-3, printed 6-86, PDF 279

Heading as printed: «٦-٨-٢-٣ اشتراطات الإطارات ذات المطاولية الكافية», opening:

> وتشتمل على اشتراطات كمرات وأعمدة الإطارات، ولا يسمح باستخدام البلاطات المسطحة كعنصر
> من عناصر الإطارات ذات المطاولية الكافية.

Then 6-8-2-3-1 «كمرات الإطارات ذات المطاولية الكافية» with items أ to و: width not
less than 250 mm or 0.3 of its depth, positive and negative capacity each not
less than 50 % of the other at the face of the support, stirrups designed with
the capacity shear, spacing limits, and the hoop requirements.

The flat-slab refusal the engine cites is this sentence, and it is a prohibition:
«ولا يسمح».

## 6-8-2-3-2, printed 6-87, PDF 280

**A correction, recorded and not overwritten.** This reading first wrote the
clause as `6-8-2-4`. The heading is printed `٦-٨-٢-٣-٢` and its Arabic-Indic
digits run right to left on the line, so in visual order it reads
`٢-٣-٢-٨-٦`; four groups were taken for five and the number came out as
6-8-2-4. The chapter has no 6-8-2-4: 6-8-2-1 (p.6-81) sends the loads to
«البند ٦-٨-٢-٢ … والبند ٦-٨-٢-٣» and nothing else, 6-8-2-2 runs 6-82 to 6-85,
6-8-2-3 runs 6-86 to 6-89, and 6-8-3 «حوائط القص» starts on 6-90. The number
below is the printed one.

Heading as printed: «٦-٨-٢-٣-٢ أعمدة الإطارات ذات المطاولية الكافية», with:

> أ. لا يقل أصغر بعد لقطاع العمود عن ٣٠٠ مم ويفضل ألا تقل نسبة البعد الأصغر إلى البعد
> الأكبر لقطاع العمود عن ٠.٤.
> ب. يجب ألا يقل بعد قطاع العمود في اتجاه طول الكمرة عن ٢٠ مثل قطر أكبر سيخ طولي ممتد
> من الكمرة عبر الوصلة.
> ج. إذا زادت قيمة الضغط المحوري في العمود عن ٠.٠٤A_g f_cu، يجب أن تحقق مقاومة العزوم
> القصوى لأعمدة الإطارات المتصلة بكمرات العلاقة التالية:
> Σ M_c ≥ 1.2 Σ M_g   Eq. [6-62]

**Two things the first pass got wrong on this page, both fixed here.** The
clause is 6-8-2-3-2, so the module and the case contract were right and this
reading was not. And the area in item ج is `A_g`, the gross area, which the
first transcription printed as Arabic letters («ساء٠.٠٤A») because a Latin `g`
after an Arabic digit was read as one. Re-read at 300 dpi on PDF 280 it is
`٠.٠٤A_g f_cu` — the engine's `A_c` in the joint-capacity comments is the wrong
letter, and the parameter is now named `grossAreaMm2` for it.

---

# Second batch: the four clauses that change a number

Same five fields, same print and sha. The offset is measured on each page's own
footer and is not carried from a neighbouring page.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-3-1-8 (Eq 6-27-a) | 6-38 | 229 | +191 |
| 6-3-1-8 (Eq 6-27-b) | 6-39 | 230 | +191 |
| 6-5-3-7 | 6-64 | 255 | +191 |
| 6-8-3-6 | 6-93 | 286 | +193 |
| 6-8-3-7 | 6-93 | 286 | +193 |

## 6-3-1-8, printed 6-38 and 6-39, PDF 229 and 230, offset +191

Heading as printed on p.6-38: «٦-٣-١-٨ العرض الفعال لشفة القطاعات على شكل حرف T أو L».
The clause body, p.6-38:

> عند تحديد المقاومة القصوى للكمرات على شكل حرف T أو L يقدر العرض الفعال في البلاطة
> بأصغر قيمة مما يلي:
> (16t_s + b) للكمرات على شكل حرف T أو (L₂/5 + b)   Eq. [6-27a]

and the continuation on p.6-39:

> (6t_s + b) للكمرات على شكل حرف L أو (L₂/10 + b)   Eq. [6-27b]

L₂ as printed on p.6-39:

> حيث L₂ هي المسافة بين نقطتي الانقلاب ويمكن تقديرها بقيمة ٠.٧٠ من البحر الفعال في
> الكمرات المستمرة من الطرفين، ٠.٨٠ من البحر الفعال في الكمرات المستمرة من طرف واحد
> … ولا يزيد العرض الفعال لشفة القطاع على عرض الجذع، وذلك لضمان الفعل الميلي بين الشفة
> والجذع … وفي حالة مشاركة الأسقف الخرسانية المتصلة بالكمرات في مقاومة قوى الضغط …
> يجب ألا يقل سمك البلاطة عن ٨٠ مم.

**Two things this changes in the code, and one it does not.** First, the L case is
not a clause of its own: it is Eq **[6-27b]** on p.6-39, inside **6-3-1-8**. The
header of `lib/flange_width.dart` cites the L limits as «ECP 203 cl 6-3-1-9
(printed 6-39)», and 6-3-1-9 is «شروط عامة» — a general-conditions clause that
does not carry these limits. Second, the numbers themselves are already right in
that file: the L branch takes 6t_s and L₂/10, so the engine no longer applies the
T limits to an edge beam. The five-field record is what is missing, not the fix.

Worked on the engine's own two rules, a 250 mm web with a 150 mm slab, 6.00 m
span, both ends continuous (L₂ = 0.70 × 6000 = 4200 mm):

- T limits, which the file used for every shape: min(16×150 + 250, 4200/5 + 250)
  = min(2650, 1090) = **1090 mm**
- L limits, Eq [6-27b]: min(6×150 + 250, 4200/10 + 250) = min(1150, 670) =
  **670 mm**

The flange width falls by 420 mm, 38.5 %. This is arithmetic on the clause and
the engine's own formula, not a beam from the user's project: no workbook is in
this clone, so the steel before and after on one of his L beams still needs the
workbook.

## 6-5-3-7, printed 6-64, PDF 255, offset +191

Heading as printed: «٦-٥-٣-٧ أدنى نسبة تسليح في الحوائط الخرسانية التي تعتبر في حكم
غير المسلحة»:

> يتطلب الأمر تزويد الحوائط الخرسانية التي تعتبر في حكم غير المسلحة سواء كانت داخلية
> أو خارجية بصلب تسليح للتحكم في الشروخ الناشئة عن الانحناء والانكماش أو فروق درجات
> الحرارة، وبحيث لا تقل مساحة صلب التسليح الكلى في كل من الاتجاهين الرأسى والأفقى عن
> ٠.٣٠ % من القطاع الخرسانى في حالة استخدام صلب طرى وعن ٠.٢٠ % في حالة استخدام صلب
> عالى المقاومة أو شبك التسليح وبحيث لا يقل الغطاء الخرسانى عن القيم الواردة بالبند
> (٤-٣-٢-٣-٤).

Then, on the same page, the opening rule:

> وفى حالة استخدام صلب عالى المقاومة أو شبك التسليح … لا يقل صلب التسليح على جانبى
> الفتحة عن نصف مساحة الصلب غير المستخدم بسبب الفتحة … ويجب وضع صلب التسليح على جانبى
> الحائط إذا زاد السمك عن ١٥٠ مم.

**The two percentages are not a direction split.** 0.30 % and 0.20 % are the same
figure in *each* direction, and which one applies is decided by the steel: mild
steel 0.30 %, high-strength steel or mesh 0.20 %. Reading them as 0.30 % vertical
and 0.20 % horizontal, as the note in circulation does, would under-reinforce the
horizontal direction of a mild-steel wall by a third.

For the record on the same subject: Table 6-14 (printed 6-62, PDF 253) gives the
minimum vertical ratio for a *loaded* wall as 0.45 % / 0.45 % / 0.80 % by steel
grade and load case, and 6-5-2-2 on the same page gives the distributed horizontal
minimum as 0.30 % for f_y = 240 and 0.25 % for f_y ≥ 350. Three different numbers
for three different walls, and 6-5-3-7 is the one that governs a wall the code
treats as unreinforced.

## 6-8-3-6, printed 6-93, PDF 286, offset +193

Heading as printed: «٦-٨-٣-٦ العناصر الإنشائية التى لا تعتبر جزءاً من النظام المقاوم
للزلازل»:

> أ. يجب أن يتوفر حد أدنى من المطلوبية في العناصر الإنشائية التى لم يتم اعتبارها
> كجزء من النظام المقاوم للزلازل ولكنها في نفس الوقت معرضة لنفس تشكلات هذا النظام.
> ب. تُصمم العناصر الإنشائية التى لا تعتبر جزءاً من النظام المقاوم للزلازل لمقاومة
> العزوم والقوى القصوى الناتجة من تأثير الإزاحة الجانبية نتيجة للزلازل، أو عمل
> التصميم والتفاصيل التى تسمح بتكوين مفصلات لدنة في هذه العناصر.
> ج. يجب أن تتوفر كانات عرضية طبقاً للبند (٦-٢-٢-٨-٢-٦) أو البند (٦-٢-٢-٨-٢-٦-٣) حتى
> يمكن تكوين مفصلة لدنة في العناصر الإنشائية التى لا تعتبر جزءاً من النظام المقاوم
> للزلازل.

## 6-8-3-7, printed 6-93, PDF 286, offset +193

Heading as printed: «٦-٨-٣-٧ الكمرات الرابطة بين حوائط القص المترابطة»:

> أ. الكمرات الرابطة التى تكون فيها نسبة البحر الصافى إلى السمك تساوى أو تزيد على ٤
> يجب أن تفي بالاشتراطات الواردة بالبند (٦-٢-٨-٣-١-٣).
> ب. الكمرات الرابطة التى تكون فيها نسبة البحر الصافى إلى السمك تساوى أو تقل عن ٢ يتم
> تسليحها باستخدام مجموعتين متقاطعتين من التسليح القطرى المتماثل حول منتصف البحر كما
> هو موضح بالشكل (٤٤-٦).

Both references are quoted as printed: 6-8-3-7 (أ) points at «٦-٢-٨-٣-١-٣», whose
digits are not in clause order, and 6-8-3-6 (ج) points at two numbers that differ
only in their last group. Neither is corrected here; a reader with the print can
see the same characters.

**On the same page, one line that decides a check the engine makes:** 6-8-3-5 (ج)
says the concrete's share may be ignored when computing the shear capacity of a
wall in the critical region «إذا كانت قوة الضغط المحورية القصوى على أسياخ التسليح في
مقاومة قوى القص التصميمية في حالة ما إذا كانت قوة الضغط المحورية القصوى في حالة
التحميل المتضمنة أحمال الزلازل تقل عن 0.05 f_cu A_c».

---

# Third batch: the clause numbers on the same pages, and the code answer

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-3-1-7 | 6-38 | 229 | +191 |
| 6-3-1-9 | 6-39 | 230 | +191 |
| 6-3-1-10 | 6-39 | 230 | +191 |
| 6-5-1 | 6-58 | 249 | +191 |
| 6-5-3 | 6-63 | 254 | +191 |

## 6-3-1-7, printed 6-38, PDF 229, offset +191

Heading as printed: «٦-٣-١-٧ حد النحافة»:

> يجب ألا يتعدى الطول غير المركزى فى الاتجاه العرضى مقاسا بين نقط الانقلاب القيم التالية:
> أ. للكمرات بسيطة الارتكاز أو المستمرة 40b أو 200b²/d أيهما أقل.
> ب. للكمرات الكابولية الممنوعة من الحركة جانبا عند الركيزة فقط 20b أو 80b²/d أيهما أقل.
> حيث: b = عرض الكمرة عند الوجه المعرض للضغط، d = العمق الفعال.

The cantilever limit is half the simply-supported one, on both terms, and only for a
cantilever held against side sway at the support. That qualifier is in the clause.

**This clause was recorded as printed 6-37, PDF 228, and it is printed 6-38, PDF 229.**
Page 228 (printed 6-37) carries figures 6-20-c and 6-20-d and ends at 6-3-1-6
«القطاعات الحرجة للعزوم وقوى القص»; the heading «٦-٣-١-٧ حد النحافة» is the next
page, read on a 400 dpi crop of PDF 229, whose footer prints «صفحة رقم: ٦-٣٨». The
same page carries the heading of 6-3-1-8 below it, which this file already placed
on 6-38 — so the two records now agree instead of contradicting each other.


## 6-3-1-9, printed 6-39, PDF 230, offset +191

Heading as printed: «٦-٣-١-٩ شروط عامة». Six items, as printed:

> ١- لكى يمكن اعتبار الكمرة فى التصميم أنها على شكل حرف T أو L يجب صب البلاطة متماسكة مع الكمرة أو ربطهما معاً بطريقة فعالة.
> ٢- يجب ألا يقل التسليح العلوى فى الشفة فى الاتجاه العمودى على اتجاه الجذع عن ٠.٣٠ % من مساحة قطاع البلاطة، وذلك لضمان الفعل المتباين بين الشفة والجذع، كما يجب أن يستمر التسليح بالعرض الكامل للشفة المذكورة فى البند (٦-٣-١-٨) ويجب ألا تزيد المسافة بين أسياخ هذا التسليح على ٢٠٠ مم.
> ٣- يجب أن تمتد الكانات من الجذع إلى السطح النهائى للشفة لضمان الفعل المتباين بين الشفة والجذع.
> ٤- عندما يستعمل قطاع على شكل حرف T للكمرات المنعزلة بفرض تزويد القطاع بمساحة ضغط إضافية، يجب ألا يقل سمك الشفة عن نصف عرض الجذع وألا يزيد العرض الفعال للشفة على ستة أمثال سمك البلاطة مضافاً إليه عرض الجذع.
> ٥- تزود الكمرات التى يزيد عمقها على ٦٠٠ مم، وذلك بخلاف سمك البلاطة، بأسياخ اكماش جانبية، لا تقل مساحتها عن ٨ % من مساحة تسليح الشد على ألا تزيد المسافة بينها على ٣٠٠ مم.
> ٦- تزود الكمرات التى يزيد عمقها على ٩٠٠ مم، وذلك بخلاف سمك البلاطة، بأسياخ اكماش جانبية، لا تقل مساحتها عن ٨ % من مساحة تسليح الشد على ألا تزيد المسافة بينها على ٣٠٠ مم ولا يقل قطر السيخ عن: φ ≥ √(s_b·b / f_y)
> حيث: φ قطر السيخ الجانبى، b عرض الكمرة وبحد أقصى ٥٠٠ مم، s_b المسافة بين الأسياخ الجانبية.

**Item 2 is the one that carries a number.** The top steel across the flange, in the
direction perpendicular to the web, is at least 0.30 % of the slab section, at
200 mm maximum spacing, and it must run the full flange width of 6-3-1-8. Item 1
is the condition that lets the shape be called T or L at all.

## 6-3-1-10, printed 6-39, PDF 230, offset +191

Heading as printed, read at 600 dpi on PDF 230: «٦-٣-١-١٠ النسبة الدنيا للتسليح
الرئيسى». The clause has one body line, and that line sits on the last two
millimetres of the page: the scan cuts it. At 600 dpi the visible part is

> … عما هو مذكور بالبند (٤-٢-١-٢-…

and the last group of the number is past the edge of the paper. **The last group
is not read, and it is not written here: the target is غير محدد — الرقم مقصوص.**
The clause it points at is a lettered sub-clause of 4-2-1-2, the branch that prints
letters: «٤-٢-١-٢-ج» on p.4-10 and «٤-٢-١-٢-د» referred to in the body of p.4-62.
That tells the reader which branch to look in. It does not tell them which letter.

**Correction, 24 December.** This note first wrote the cross-reference as
`4-2-1-2-ج` and called it legible at 400 dpi. It was not legible: the tail of the
line is cut off, and the `-4-` was filled in from the shape of the fragment rather
than read from it. The second correction on the same note: with the tail off the
paper, the `ج` was then filled in from the lettered-branch rule, which is a guess
wearing the clothes of an inference. **The record now says the target is not
determined, and says why.** Nothing is recorded under 4-2-1-2-ج on the strength
of this cross-reference; that clause was read on its own page (p.4-10) and its
entry stands on that reading, not on this one.

## 6-5-1, printed 6-58, PDF 249, offset +191

Heading as printed: «٦-٥ الحوائط / ٦-٥-١ عام»:

> ١- تُعرف الحوائط على أنها أعضاء لوحية عادة تكون رأسية ويكون البعد الأطول لقطاعها أكبر من خمسة أمثال البعد الأصغر، ولا يقل سمك الحائط عن ١٢٠ مم. وتنقسم الحوائط الخرسانية إلى:
> أ. حوائط خرسانية مسلحة. ب. حوائط خرسانية تعتبر فى حكم غير المسلحة.
> ٢- تُقسم الحوائط المسلحة إلى: أ. حوائط حاملة وهى معرضة أساساً إلى قوى ضغط مصحوبة أو غير مصحوبة بقوى أفقية. ب. حوائط تدعم الحوائط الحاملة ضد الانبعاج، ويمكن أن تعمل كحوائط حاملة فى نفس الوقت. ج. حوائط غير حاملة معرضة لوحدها بالإضافة إلى القوى الأفقية.
> ٣- يُعتبر الحائط مقاوماً جانبياً إذا كان المبنى مقيّداً جانبياً طبقاً للبند (٦-٤-٣) وتكون الحوائط مصممة لتحمل ٢.٥ % من إجمالى الأحمال الرأسية للمبنى كأحمال أفقية.
> ٤- الحوائط المستخدمة كجزء من النظام الإنشائى المقاوم للزلازل تنطبق عليها الاشتراطات الواردة فى بند (٦-٨-٣).

**The 2.5 % line is in item 3**, and it is a condition on calling the wall a
lateral-load-resisting element, not an alternative to the seismic design in 6-8-3.

## 6-5-3, printed 6-63, PDF 254, offset +191

Heading as printed: «٦-٥-٣ الحوائط الخرسانية التى تعتبر فى حكم غير المسلحة»:

> يشمل ذلك حوائط خرسانية نسب التسليح بها لا تفي بالشروط الواردة فى البنود السابقة من هذا الباب، ولذا تُعتبر فى التصميم حوائط غير مسلحة، ويجب ألا تقل نسب التسليح بها عما هو وارد فى البند (٦-٥-٣-٧) كما يجب ألا يقل سمكها عن ١٢٠ مم.

Its sub-clauses on the same page: 6-5-3-1 (التصميم — no tensile stresses; a 20 % cut in
concrete capacity is allowed via the simplified method of 6-5-2-1), 6-5-3-2 (حدود
النحافة — λ ≤ H₀/t with H₀ per 6-1-4-5), 6-5-3-3 (الحدود الدنيا للامركزية — design for
an eccentricity of at least 0.05t or 20 mm, whichever is greater). 6-5-3 then sends
the reinforcement minimum to 6-5-3-7, which is the clause read in the second batch.

## The code answer on 6-3-1-8, stated from the code

`apps/mobile_app/lib/flange_width.dart` applies the L limits, not the T limits, to
an L section:

- line 190: `final slabTerm = webWidthMm + (isL ? 6 : 16) * slabThicknessMm;`
- line 194: `final slabLabel = isL ? '6 ts' : '16 ts';`

So the answer to the question as put is: **the file applies Eq [6-27b] to L**. What
it does not do is name it that way — its `clause` getter returns `flangeClauseL`,
the string `'ECP 203 cl 6-3-1-9 (printed 6-39)'`, and 6-3-1-9 is «شروط عامة». The
number in the file is a clause number one along from the one the print puts these
limits under. That is a citation defect in the code, not a design defect, and the
code belongs to its owner.

## The 0.50 % in walls_engine, said plainly

`apps/mobile_app/lib/walls_engine.dart` line 446 multiplies `areq` by 0.005 — 0.50 %
against a code minimum of 0.30 % for mild steel in 6-5-3-7. That is **more** steel
than the clause asks for, not less: it is not a shortfall, and it does not make a
wall unsafe. What it does do is print a number a reader can check against the code
and find unexplained. The 0.005 is not traced back to its source here, and the file
is not edited: the wall agent owns it. Whoever does trace it should be able to say
which clause or which of the user's own rules 0.50 % comes from, or replace it with
the clause's 0.30 / 0.20 by steel grade in each direction.

## Two clauses not yet pinned

`6-2-1-3-2` and `6-2-1-3-4` were not recorded. The clause 6-2-1-3 family — the
distribution of bending moments between column strips and middle strips — runs
across printed 6-23 to 6-25 (PDF 214 to 216, offset +191), and the items on those
pages print as أ، ب، ج، د، هـ under a clause number the scan does not resolve at
this resolution. The lettered items and Table 6-4 are legible; the clause numbers
that would bind them to 6-2-1-3-2 and 6-2-1-3-4 are not. They stay unrecorded
rather than attributed by position.

---

# Fourth batch: the two clauses that were hunted on the wrong pages

They are not on printed 6-23 to 6-25. The code itself says where they are —
`lib/layout_engine.dart:265`, `lib/slab_engine.dart:35` and
`tool/citations.txt:269` all give p.6-7 and p.6-9 — and they read there.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-2-1-3-2 | 6-7 and 6-8 | 198 and 199 | +191 |
| 6-2-1-3-4 | 6-9 | 200 | +191 |

## 6-2-1-3-2, printed 6-7 and 6-8, PDF 198 and 199, offset +191

Heading as printed on p.6-7: «٦-٢-١-٣-١ البلاطات المصمتة المستطيلة ذات الاتجاهين», and
its sub-clause «٦-٢-١-٣-٢ السمك الأدنى»:

> ◆ يحدد السمك الأدنى للبلاطات بحيث لا يتجاوز حد الترخيم طبقاً للاشتراطات الواردة فى
> البند (٣-٤)، كما يجوز الاستغناء عن حساب الترخيم إذا كان سمك البلاطة فى المبانى
> العادية لا يقل عن القيم المعطاة بالمعادلة ٤-٨٢.

**Correction, 26 Dec 2026:** this quote read «٤-٨٠» and the page prints **٤-٨٢** —
read on p.6-7 at 600 dpi, where the line prints «المعادلة ٤-٨٢» (the digit is a ٢, not a
٠, and it is the same [4-82] the exemption in 4-3-1-3-2 on p.4-66 points to). The number
in the heading above was checked on the same pass and stands: 6-2-1-3-2, p.6-7 and p.6-8.
> ◆ يشترط ألا يقل سمك البلاطات بأية حال عن الآتى:
> للبلاطات بسيطة الارتكاز: t_min = a/35   Eq. [6-6a]
> (p.6-8) للبلاطات المستمرة من ناحية واحدة: t_min = a/40   Eq. [6-6b]
> للبلاطات المستمرة من ناحيتين: t_min = a/45   Eq. [6-6c]
> حيث a هى البحر القصير الفعال للبلاطة مع مراعاة ما جاء بالفقرة ٣، ٤ بالبند (٦-٢-١-٢-١).

**«بأية حال» is the load-bearing word.** The a/35, a/40, a/45 minimums are not
conditional on a deflection check being done; they apply in every case, and the
deflection route (Eq 4-82, cl 4-3-1-3-2) is the alternative to computing deflection,
not to the thickness floor. That is what `slab_thickness_path.dart` already
implements at line 116.

## 6-2-1-3-4, printed 6-9, PDF 200, offset +191

Heading as printed: «٦-٢-١-٣-٤ تسليح البلاطات ذات الاتجاهين»:

> أ. لا تزيد أكبر مسافة بين أسياخ التسليح الرئيسى فى مناطق العزوم على ٢٠٠ مم، ويجب ألا
> تقل مساحة مقطع التسليح فى الاتجاه الثانوى عن ربع مساحة مقطع التسليح الرئيسى، وألا
> يقل العدد فى مناطق العزوم عن خمسة أسياخ فى المتر. وبالنسبة للاشتراطات الأخرى
> للتسليح يرجع للبند (٦-٢-١-٣-٣).
> ب. يمكن تخفيض التسليح الموجب الآخر للمستمرة للبلاطة ويوازيها، عندما تكون البلاطة
> مستمرة فى اتجاه عمودى على هذه الأحرف، ويمكن التخفيض بمقدار الربع، وفى عرض من البلاطة
> لا يزيد على ربع أقصر بعد فى الباكية مع مراعاة ما ورد بالفقرة (١) عليه.

**The 200 mm cap the footing engine cites is in item أ**, and it is a slab clause.
`lib/footing_engine.dart:718` says exactly that in its own comment; the reading
confirms it and adds the two neighbours in the same item that a footing would
also have to meet if the clause were applied to it: secondary steel at a quarter
of the main steel, and five bars a metre in the moment regions.

## The two clauses in the code

Both are cited, and both are cited where the print puts them:

- `6-2-1-3-2` — `lib/layout_engine.dart:265`, `:416`, `:1669`, `:1680`;
  `lib/slab_engine.dart:35`, `:70`; `lib/slab_thickness_path.dart:8`, `:29`,
  `:105`, `:116`, `:119`, `:170`, `:256`, `:270`; `lib/slab_two_way.dart:320`;
  `lib/stair_engine.dart:292`, `:293`, `:295`; `lib/layout_screen.dart:1505`;
  `test/slab_min_thickness_test.dart:7`.
- `6-2-1-3-4` — `lib/footing_engine.dart:718` (as 6-2-1-3-4-a, p.6-9);
  `lib/layout_engine.dart:740`; `tool/citations.txt:269`, `:270`, `:283`.

No unsupported citation was found: every occurrence of either number points at the
page the print puts it on. The earlier note that these two clauses were «غير
مقروء» was wrong about where they are, not about whether they exist, and it is
corrected here rather than left standing.

---

# Fifth batch: the foundations clause, and what the footing engine cites

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-7-1 (items 1-5) | 6-69 | 260 | +191 |
| 6-7-2-2-4, 6-7-2-6, 6-7-2-7-6 | 6-70 and 6-71 | 261 and 262 | +191 |

## 6-7-1, printed 6-69, PDF 260, offset +191

Heading as printed: «٧-٦ الأساسات / ٦-٧-١ اعتبارات عامة». Item 2:

> يجب استيفاء الحد الأدنى لصلب التسليح حسب ما يلي:
> ◆ في حالة إستخدام الصلب الطرى العادى لا تقل نسبة التسليح عن ٠.٢٥ % من مساحة القطاع
> الخرسانى (A_c).
> ◆ في حالة إستخدام الصلب ذو النتوءات عالى المقاومة لا تقل نسبة التسليح من مساحة القطاع
> الخرسانى الفعلى (A_c) عن القيم التالية:
> • ٠.١٥ % من مساحة القطاع الخرسانى الفعلى (A_c) فى حالة f_cu ≤ 30 N/mm²
> • ٠.١٨ % من مساحة القطاع الخرسانى الفعلى (A_c) فى حالة f_cu ≥ 40 N/mm²
> • تؤخذ النسبة من العلاقة الخطية للنسب السابقة فى حالة 30 < f_cu < 40 N/mm²
> • ويحد أدنى عدد ٥ أسياخ قطر ١٢ مم فى المتر وللأساسات الشريطية يمكن استخدام أسياخ قطر
> ١٠ مم.

Item 3:

> الحد الأدنى لمساحة مقطع تسليح الانكماش والحرارة ٠.١٠ % من مساحة القطاع الخرسانى وألا
> يقل عن ٢٠ % من مساحة التسليح الرئيسى فى حالة التسليح العمودى على صلب تسليح الشد وفى
> مستواه.

Items 1, 4 and 5 as printed cover the plan area from the loads, punching and the depth of
a footing with a moment, and the minimum thickness of isolated footings and pads.

## What the footing engine cites, and what it does not apply

`apps/mobile_app/lib/footing_engine.dart:718` carries the 200 mm cap as
«cl. 6-2-1-3-4-a, p.6-9 — a SLAB clause», and says §6-7 carries no spacing cap for
footings, so the cap is the app's own assumption. **On printed 6-69 to 6-72 there is
no maximum-spacing clause for footing bars.** The 200 mm is therefore a practice
figure, and the citation to a slab clause is the wrong name for it: the file should
say «practice», not a clause number.

The same file at line 679-692 builds the minimum as 0.25 % mild steel, a band
between 0.15 % and 0.18 % for deformed steel, and a 565 mm² floor (five 12 mm bars a
metre). **All three of those are printed in 6-7-1 item 2 on p.6-69**, including the
five-bars-a-metre line and the 10 mm allowance for strip footings. The clause the
file should be citing for them is 6-7-1, not a slab clause.

The file's own comment says the shrinkage rule «puts no clause number on that rule»
because 6-7-1 «has no numbered sub-clauses». That is not what the page shows:
6-7-1 carries numbered items 1 to 5, and item 3 is the shrinkage and temperature
rule — 0.10 % of the concrete section and not less than 20 % of the main steel,
where the steel is perpendicular to the tension steel and in its plane.

**One rule of the three in 6-2-1-3-4-a is not applied at all.** The file takes
`math.max(flexuralSteel, asMinTotalMm2)` in each direction independently. Nothing
checks that the secondary direction is at least a quarter of the main direction, so
where the main direction is heavily reinforced the secondary can fall below the
quarter the clause asks for. The other two — the 200 mm cap and five bars a metre —
are applied, one as an assumption and one as a floor.

`lib/footing_engine.dart` is not edited here. The three findings above are for the
agent who owns it.

---

# كل بند مسجّل، والتطبيق بيمتثله كله ولا جملة منه

الفكرة من 6-2-1-3-4-أ: البند اللي بيتستشهد بيه بيتمتثل له كله. اللي بيمتثل لجملة
واحدة ويسمّي البند باسمه بيقول للمهندس إنه مطابق وهو مش مطابق. فده جرد لكل بند في
الملف ده على التطبيق، بالكود مش بالانطباع.

**مطبّق** = كل قاعدة في البند موجودة في الكود. **جزء** = بعض القواعد بس، أو القاعدة
موجودة ولسه عليها REVIEW. **مش مطبّق** = مفيش أي حاجة منه في الكود.

| البند | ص مطبوعة | الحالة | الناقص، بالكود |
| --- | --- | --- | --- |
| 4-2-2-3 | 4-25 | مطبّق | `punching_engine.dart` — المقاومة والسقف، و`pile_cap_engine.dart` للثقب في الهامات |
| 4-3-1 | 4-60 و4-65 | جزء | **صفحة 4-65 اتقرأت ٢٦ ديسمبر**. جدول (4-10) مطبوع فيها، والقسمة على **Eq [4-81] = 0.40 + f_y/700** مطبوعة تحته بنصها — فالصيغة في `layout_engine.dart:1973` مطابقة للصفحة، والـREVIEW بقى على حالتين مش على الصيغة: (١) البند بيقول القسمة دي لحد f_y = 500؛ وفوق كده يحب حساب الترخيم بدقة — والتطبيق بيقسم على أي f_y. (٢) بند هـ: للقطاعات على شكل T تتعدل قيم (ب) بمعامل C من شكل (3-24) حسب نسبة عرض الجذع لعرض الشفة (٠٫٨٠ إلى ١٫٠٠) — ومش مطبق. الموضع: `layout_engine.dart:762` و`:1973` |
| 4-3-1-1-2 | 4-62 | مطبّق | `beam_engine.dart` — حساب الترخيم اللحظي، و`slab_deflection.dart` للبلاطات |
| 4-3-1-3-2 | 4-66 | مطبّق | `slab_deflection.dart` — معامل الزحف |
| 6-8-2-1 | 6-81 | جزء | خصم ٠٫٨٥R مطبّق — `seismic_engine.dart` (الخصم عند ١٤٨٧)؛ شرطَي أ و ب (إزاحة محور الكمرة، وعرض الكمرة) مش في الكود |
| 6-8-2-3 | 6-86 | جزء | منع البلاطة المسطحة مطبّق — `seismic_engine.dart`؛ اشتراطات كمرات المطاولية الكافية (٢٥٠ مم، ٥٠٪ سعة، كانات) مش في الكود |
| 6-8-3-3 | 6-91 | مطبّق | **اتصحح ٢٦ ديسمبر**: `wallSeismicMinimums` في `walls_engine.dart` بيحسب الحدين (٠٫٢٥٪ رأسي وأفقي على `acMm2`)، والأكبر من ٦-٥، وحد ١٠ مم و٢٠٠ مم، وكانات 6-8-3-3-2 ج بمشغّل ١٪. اللي كان ناقص هو **الصفوف على تاب التحقق**، مش الحساب: `wallVerification` كان بيعرض ٥ صفوف ومفيش واحد فيهم بيسيب 6-8-3-3. الصفوف الستة اتبنت في `element_checks.dart` |
| 6-8-2-3-2 | 6-87 | مطبّق | **اتصحح ٢٦ ديسمبر**: `SeismicActions.jointCapacity` (في `seismic_engine.dart`) **متنادى منها** في `frame_joint_checks.dart:310`، والصف بيعرض ΣM_c مقابل ١٫٢ΣM_g. اللي ناقص هو مدخل: العمود اللي فوق العقدة مش في الموديل، والصف بيقول كده. الـ٣٠٠ مم ونسبة ٠٫٤ و٢٠φ في `frame_joint_checks.dart` بند أ و ب |
| 6-3-1-8 | 6-38 و 6-39 | مطبّق | الأرقام صح؛ الاسم غلط (بيسمّي 6-3-1-9). الموضع: `flange_width.dart` — حدود عرض الشفة |
| 6-5-3-7 | 6-64 | مش مطبّق | الحائط من الفئة دي مش بيتصمم أصلًا — `walls_engine.dart:852` بيرفضه بـREVIEW. **الموضع اتأكد ٢٦ ديسمبر**: `:323` بقى سطر فاضي بعد ما الملف اتحرك، وتست `readings_register_test` هو اللي لقطه |
| 6-8-3-6 | 6-93 | مش مطبّق | `wall_guide.dart` مسجّله `missing` |
| 6-8-3-7 | 6-93 | مش مطبّق | `wall_guide.dart` مسجّله `missing` |
| 6-3-1-7 | 6-38 | مطبّق | `beam_engine.dart` — الطول غير المستند، والصف `lateral` على تاب الكمرة |
| 6-3-1-9 | 6-39 | مطبّق | البنود ١-٦ في `beam_engine.dart`؛ بند ٢ موقوف على سمك البلاطة، وبيقول كده |
| 6-3-1-10 | 6-39 | مطبّق | **اتقرأ على الصفحة ٢٦ ديسمبر**: «النسبة الدنيا للتسليح الرئيسي — لا تقل نسبة التسليح بالكمرة عما هو مذكور بالبند 4-2-1-2 (ج)». فهو إحالة لنسبة التسليح الرئيسي، **ومش** عن توزيع الثلث في الشفة — اللي كان مكتوب هنا قبل كده. زيادة الـ٣٠٪ مطبّقة في `beam_engine.dart:701`. وشرط الشفة المطبوع فعلاً في الصفحة دي هو بند 6-3-1-9 فقرة ٢: تسليح علوي عرضي في الشفة لا يقل عن ٠٫٣٪ من مساحة القطاع، بتباعد ما يزيدش عن ٢٠٠ مم |
| 6-5-1 | 6-58 | جزء | سمك ١٢٠ مم مطبّق — `walls_engine.dart`. بند ٣ مقروء على الصفحة ٢٦ ديسمبر: الحائط يُعتبر **مقيّداً جانبياً** لو المبنى مقيّد جانبياً طبقاً للبند 4-6-2 **وتكون الحوائط مصممة لتحمل ٢٫٥٪ من إجمالي الأحمال الرأسية للمبنى كأحمال أفقية** — يعني قوة أفقية للتصميم، مش حد أدنى لنسبة التسليح، وهي شرط عشان المبنى يتحسب مقيّد جانبياً. مش في الكود، ولا في المحرك ولا في أي صف فحص |
| 6-5-3 | 6-63 | مش مطبّق | المحرك بيرفض الفئة بـREVIEW ومبيحسبش حاجة — `walls_engine.dart:852` |
| 6-2-1-3-2 | 6-7 و 6-8 | مطبّق | `slab_engine.dart` — الحد الأدنى للسمك ونسب التسليح |
| 6-2-1-3-4 | 6-9 | مش مطبّق | في البلاطات: السقف ٢٥٠ مم مش ٢٠٠ (`slab_two_way.dart:253`)، ومفيش ربع ولا خمسة أسياخ. وفي القواعد: الاستشهاد موجود كافتراض |
| 4-2-1-2-ه | 4-10 | جزء | **اتقرأ على الصفحة ٢٦ ديسمبر**. فقرة ٢: يجوز توزيع جزء من أسياخ الشد على شكل حرف T أو L ناحية الشفة بحيث لا يتجاوز ثلث مساحة التسليح الرئيسي في العرض الفعال للشفة طبقاً للبند 8-1-3-6 أو عرض يساوي ٠٫١٠ البحر الخالص أيهما أقل، وفي هذه الحالة يلزم حساب وتوافر التسليح العرضي اللازم لنقل قوى القص الناشئة عن وضع أسياخ التسليح خارج الجذع. فالثلث **إجازة مش شرط**: المحرك بيحط التسليح كله في الجذع (`beam_engine.dart:498` للعرض، و`:701` للحد الأدنى) ومابيعرضش التوزيع، وبالتالي مابيستحقش حساب التسليح العرضي. لو عرضه يوم، يستحق الاتنين. والحرف الصح للبند **هـ** مش ج |
| 6-7-1 | 6-69 | مطبّق | **اتصحح ٢٦ ديسمبر**: النسبة و٥ أسياخ/م في `footing_engine.dart`، وربع الرئيسي في `quarterOfEachOther` (`footing_engine.dart:53`)، وقاعدة ٠٫١٠٪ / ٢٠٪ في `asShrinkageFloorMm2` و`asSecondaryRequiredMm2` مع صف `shrinkage_steel` على تاب القواعد. والربع مش بيتفعّل في أي تصميم لحد دلوقتي لأن نسبة الاتجاهين مابتعدّيش ٤ |

**تصحيح ٢٦ ديسمبر ٢٠٢٦: الجدول ده اتراجع على الكود صف بحساب.** سبعة صفوف كانت
مكتوبة «مش مطبّق»، واتفحصوا واحد واحد: **اتنين منهم غلط** — 6-8-3-3 مطبّق في
`walls_engine.dart` (الناقص كان الصفوف على التاب، لا الحساب)، و6-8-2-3-2 موصول في
`frame_joint_checks.dart:310` (الناقص كان العمود اللي فوق العقدة في الموديل).
الخمسة الباقية — 6-5-3-7، 6-8-3-6، 6-8-3-7، 6-5-3، 6-2-1-3-4 — لسه صح:
`read_clauses.dart` مسجّل الأولين `missing`، و`walls_engine.dart` بيرفض فئة
6-5-3 بـREVIEW، و`slab_two_way.dart` ماسك ٢٥٠ مم بدل ٢٠٠ في 6-2-1-3-4.

**وبعدها السبعة اللي كانوا «جزء»:** 6-7-1 بقى **مطبّق** بعد ما اتوصّل الربع وحدّ
٠٫١٠٪ / ٢٠٪ بالكود، و4-2-1-2-ج و6-3-1-10 زيادة الـ٣٠٪ فيهم **مطبّقة** في
`beam_engine.dart:701` مش ناقصة. يعني من أربعتاشر صف اتراجعوا (٧ «مش مطبّق» و٧
«جزء»)، **خمسة** كانوا غلط أو ناقصين: اتنين مطبّقين كانوا مكتوبين مش مطبّق، وواحد
بقى مطبّق بعد شغل الليلة، واتنين الـ٣٠٪ فيهم مطبّقة. واللي فضل ناقص فعلاً:
تسليح الشفة العرضي ٠٫٣٪ في 6-3-1-9 فقرة ٢ (اتقرأ ٢٦ ديسمبر ومش مطبق)، والـ٢٫٥٪ في 6-5-1 اتقرأ، وموضع
4-3-1 اللي اتحرك.

**كل صف في الجدول بيسمّي الوظيفة أو الملف اللي بيقوم عليه**، عشان اللي بيقرا
يفحص الكود بدل ما يثق في الصف.

**الدرس:** صف «مش مطبّق» هو ادّعاء زيه زي أي رقم. اللي بيقروا الجدول بيبنوا عليه
صفوف، وصف بيقول «المحرك مابيفحصه» عن بند مطبّق هو الغلط اللي بيشتكي منه.

**سبعة مطبّق، سبعة جزء، سبعة مش مطبّق (٧ · ٧ · ٧)** — بالأرقام اللي قبل التصحيح. ستة محتاجين شغل تصميم مش استشهاد:
ربع 6-2-1-3-4-أ في القواعد، وسقف ٢٠٠ مم في البلاطات، واشتراطات كمرات
المطاولية الكافية، والـ٢٫٥٪ في 6-5-1، وأعمدة المطاولية الكافية (6-8-2-3-2)
اللي فحصها مكتوب في المحرك ومحدش بيناديه، والحد الأدنى الزلزالي لتسليح حوائط القص
(6-8-3-3).

---

# Sixth batch: the minimum steel of a beam, and the clause it points at

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 4-2-1-2-ج | 4-10 | 90 | +80 |

## 4-2-1-2-ج, printed 4-10, PDF 90, offset +80

Heading as printed: «٤-٢-١-٢-٤-ج الحد الأدنى لصلب التسليح فى القطاعات المعرضة
لعزوم انحناء». Item 1:

> ١. للتحكم فى تشرخ العناصر المعرضة للعزوم والمزودة بتسليح ناشئ الشد وكذلك لضمان
> مطاولية كافية بها، يشترط للحالات التى تكون نسبة التسليح المحسوبة لمقاومة عزوم
> الانحناء طبقا للبند (٤-٢-١-٢-٤-أ) أقل من (٤-٩) أن تؤخذ أدنى نسبة تسليح فى القطاع
> تزيد بمقدار ٣٠٪ عن تلك النسبة المحسوبة، وبشرط ألا تتعدى تلك النسبة بعد الزيادة
> القيمة المعطاة فى المعادلة (٤-٩).
>
> A_s,min = 0.225 √f_cu / f_y ≥ 1.1 / f_y      Eq. [4-9]
>
> وعلى ألا تقل نسبة تسليح القطاع لتلك الحالات عن القيم التالية:
> ◆ فى حالة إستخدام الصلب الطرى العادى لا تقل نسبة التسليح عن ٠.٢٥ % من مساحة
> القطاع الخرسانى الفعلى (A_c).
> ◆ فى حالة إستخدام الصلب ذو النتوءات عالى المقاومة لا تقل نسبة التسليح من مساحة
> القطاع الخرسانى الفعلى (A_c) عن القيم التالية:
> • ٠.١٥ % … فى حالة f_cu ≤ 30 N/mm²
> • ٠.١٨ % … فى حالة f_cu ≥ 40 N/mm²
> • تؤخذ النسبة من العلاقة الخطية للنسب السابقة فى حالة 30 < f_cu < 40 N/mm²
>
> **مع ملاحظة أنه فى حالة القطاعات بشكل T و L، يتم حساب الحد الأدنى لصلب التسليح
> باستخدام عرض الجذع.**

**That word was read as «الجناح» first, on a full-page image at 120 dpi, and it is
«الجذع».** A 600 dpi crop of the line (PDF 90, the line above item 2) shows the
ج and the ع of الجذع; the two words are close enough in a low-resolution scan to
turn a beam's design over, and one of them was passed on before the crop was
made. The rule this file now carries at its head is the one that stops it.

Item 2, on the same page:

> ٢. فى حالة وقوع شفة القطاع على شكل حرف T ناحية الشد يجوز توزيع جزء من أسياخ
> التسليح بما لا يتجاوز ثلث مساحة التسليح الرئيسى فى العرض الفعال للشفة طبقا للبند
> (٦-٣-١-٨) من هذا الكود أو عرض يساوى ٠.١٠ البحر الخالص للكمرة أيهما أقل. وفى هذه
> الحالة يلزم حساب وتوافر التسليح العرضى اللازم لنقل قوى القص الناشئة عن وضع أسياخ
> التسليح خارج الجدع.

Item 3 sends the slab minimums to 6-2-1-3-1 for one-way and to 6-2-1-3-4-ج for
two-way.

## The beam engine against this clause

`apps/mobile_app/lib/beam_engine.dart:498`:

```dart
final asMinTotalMm2 = maxOf2(0.225 * sqrtOf(fcu) / fy, 1.1 / fy) * width * dB;
```

The two terms of Eq [4-9] are there and they are right, and **`width` is the web
width, which is the width the clause's note names.** On this clause the file is
right, and an earlier note in this batch that called it short was a misreading of
one word of the print, corrected above.

Two rules of the clause are still absent: the 30 % increase over the calculated
ratio where that ratio falls below Eq [4-9], and item 2's permission to place up
to a third of the main steel in the flange, which carries a transverse-steel
obligation with it. So the verdict is **part**: the equation and the width are
right, and two of the clause's rules are not in the code.

`beam_engine.dart` is not edited here.

---

# Seventh batch: the punching equations, and a number that is not there

The equations below are not clauses of their own: [4-45] belongs to item 4 of
4-2-2-3, and [4-46-a], [4-46-b], [4-46-c] and [4-47-a], [4-47-b] are the
equations of items 4 and 5 on the next page. The table records the clause, and
the prose names the equation.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 4-2-2-3 | 4-27 | 107 | +80 |
| 4-2-2-3 | 4-28 | 108 | +80 |

## 4-2-2-3 item 4, printed 4-27, PDF 107, offset +80

> ٤. حالة مقاومة القص الثقاب في البلاطات والقواعد بواسطة الخرسانة فقط وبدون مشاركة
> من صلب التسليح.
> يحدد سمك البلاطة والقاعدة اللازمة في الحالات التي يتم فيها مقاومة القص الثقاب
> بواسطة الخرسانة فقط وبدون مشاركة من صلب التسليح وفقا للمعادلة التالية:
>
> q_cup(uncracked) ≥ q_up      Eq [4-45]
>
> تؤخذ مقاومة الخرسانة الاعتبارية للقص الثقاب الأصغر من الآتي:

and the two equations that follow, on printed 4-28, PDF 108:

> q_cup(uncracked) = 0.8 λ_s (α d / b_o + 0.2) √(f_cu / γ_c)      Eq [4-46-a]
>
> q_cup(uncracked) = 0.316 λ_s [0.5 + (a/b)] √(f_cu / γ_c)      Eq [4-46-b]
>
> λ_s = (1000 / d)^0.25 ≤ 1
>
> q_cup(uncracked) ≤ 0.316 λ_s √(f_cu / γ_c)      Eq [4-46-c]
> وبحد أقصى ١٫٧٠ ن/مم²

and item 5, the case with shear reinforcement, on the same page:

> ٥. حالة مقاومة القص الثقاب في البلاطات والقواعد بمشاركة الخرسانة وبمشاركة صلب
> تسليح الثقاب المكون من كانتات
> q_up(cracked) = 0.12 λ_s √(f_cu / γ_c) + q_sup ≤ q_sup-max      Eq [4-47-a]
> q_sup = A_s f_y / (s b_o γ_s)      Eq [4-47-b]

## The number that is not on these pages

**There is no `0.16 √(f_cu/γ_c)` on printed 4-26, 4-27 or 4-28.** The coefficients
the print carries are 0.8 and 0.316 in Eq [4-46-a] and [4-46-b], 0.316 again in
the cap [4-46-c], and 0.12 for the cracked case [4-47-a]; the ceiling is 1.70
N/mm². γ_c appears as a symbol in these equations and its value is not printed on
these pages.

Anyone holding a 0.16 for punching should say which page it came from before it
goes into a check. What is on 4-25 is the principle (4-2-2-3 item 1-أ: the
concrete alone resists punching, no steel), on 4-26 is the stress [4-44]
q_up = Q_up/(b_o d) and the critical sections, on 4-27 is the condition [4-45],
and the resistances are [4-46] and [4-47] on 4-28.

---

# Eighth batch: the two ductility grades, and what earns R

The offset moves on this stretch: +191 up to PDF 276, then PDF 277 and 278 are
duplicated pages and the offset is +193 from there. 6-86 is PDF 279, not 277.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-8-2-1 | 6-81 | 272 | +191 |
| 6-8-2-2 (beams, limited) | 6-83 and 6-84 | 274 and 275 | +191 |
| 6-8-2-2-3 (columns, limited) | 6-84 | 275 | +191 |
| 6-8-2-3-1 (beams, adequate) | 6-86 | 279 | +193 |
| 6-8-2-3-2 (columns, adequate) | 6-87 | 280 | +193 |

## 6-8-2-1, printed 6-81, PDF 272, offset +191

> تنقسم الإطارات المقاومة للزلازل إلى إطارات ذات مطاولية محدودة وإطارات ذات
> مطاولية كافية طبقاً للاشتراطات الواردة في كل من البند ٦-٨-٢-٢ الخاص بالإطارات ذات
> المطاولية المحدودة والبند ٦-٨-٢-٣ الخاص بالإطارات ذات المطاولية الكافية ويتم
> تحديد معامل تعديل ردود الأفعال (R) لكل منها طبقاً للكود المصري لحساب الأحمال على
> المنشآت (كود رقم ٢٠١ وتعديلاته).
>
> ◆ في حالة عدم الالتزام بالاشتراطات الواردة بالبند ٦-٨-٢-٢ الخاص باشتراطات
> الإطارات ذات المطاولية المحدودة يتم حساب أحمال الزلازل للإطار باستخدام ٨٥٪ من
> قيمة معامل تعديل ردود الأفعال (R) الخاص بالإطارات المقاومة للزلازل ذات المطاولية
> المحدودة …

**R is tied to الالتزام بالاشتراطات — compliance with the requirements, not the
declared intention.** The grade is a statement about detailing that exists. A
frame that meets 6-8-2-3 has the 7.0 of table (8-8); one that meets 6-8-2-2 has
5.0; one that meets neither takes 85 % of the limited value, 4.25.

## 6-8-2-2, printed 6-83 and 6-84, PDF 274 and 275, offset +191

Heading on p.6-83: «٦-٨-٢-٢ كمرات الإطارات ذات المطاولية المحدودة». Items أ and
ب are on 6-83:

> أ. بصمم قطاع الكمرة عند وجه الركيزة لمقاومة عزوم موجبة قصوى لا يقل مقدارها عن
> ثلث العزوم السالبة القصوى الناتجة من التحليل الإنشائي للمبنى.
> ب. يجب ألا يقل مقدار مقاومة القطاع لكل من العزوم السالبة أو الموجبة عند أي قطاع
> في الكمرة عن خمس قيمة أكبر عزم عند وجه أي من الركيزتين.

Items ج to هـ are on 6-84:

> ج. يتم حساب قوى القص التصميمية القصوى بفرض تولد عزوم الانحناء القصوى بإشارتين
> مختلفتين عند نهايتي الكمرة (شكل ٦-٣٩) مع أخذ تأثير الأحمال الرأسية المصاحبة
> للزلازل في الاعتبار.
> د. توزع الكانات في المناطق الحرجة بحيث لا تبعد أول كانة أكثر من ٥٠ مم من وجه
> الركيزة، ولا تزيد المسافة بين الكانات على الأقل من: ربع عمق الكمرة · ثمانية أمثال
> قطر أصغر سيخ طولي في قطاع الكمرة · ٢٤ مرة قطر الكانة · **٢٠٠ مم**
> هـ. لا تزيد المسافة بين الكانات في باقي طول الكمرة على نصف عمق الكمرة أو ٢٠٠ مم
> أيهما أقل.

**Item ج does not say the concrete's shear share is ignored.** That sentence is in
6-8-2-3-1 (د), the adequate grade, and nowhere in 6-8-2-2.

## 6-8-2-2-3, printed 6-84, PDF 275, offset +191

Heading as printed: «٦-٨-٢-٢-٣ أعمدة الإطارات ذات المطاولية المحدودة». Item أ:

> يجب ألا تزيد المسافة بين الكانات على (s_o) وذلك في المناطق الحرجة، حيث (s_o)
> تساوى القيمة الأصغر مما يلي كما هو موضح بشكل (٧-٧-١): ثمانية أمثال قطر أصغر سيخ
> تسليح بالعمود عند استخدام صلب تسليح إجهاد خضوعه ٤٢٠ ن/مم² و٦ أمثال أصغر سيخ
> تسليح بالعمود عند استخدام صلب تسليح إجهاد خضوعه ٥٠٠ ن/مم² …

**A numbering note, recorded and not corrected:** the print numbers the limited
beams **6-8-2-2** and the limited columns **6-8-2-2-3**, with no -2-1 or -2-2 on
these pages. The number is written here as the page prints it.

## 6-8-2-3-1, printed 6-86, PDF 279, offset +193

Heading: «٦-٨-٢-٣-١ كمرات الإطارات ذات المطاولية الكافية», under 6-8-2-3 «اشتراطات
الإطارات ذات المطاولية الكافية» whose opening is «تشتمل على اشتراطات كمرات وأعمدة
الإطارات، ولا يسمح باستخدام البلاطات المسطحة كعنصر من عناصر الإطارات ذات المطاولية
الكافية».

> أ. لا يقل عرض الكمرة عن ٠.٣٠ من عمقها وبحد أدنى ٢٥٠ مم.
> ب. لا تقل مقاومة القطاع للعزم الموجب عند وجه الركيزة عن ٥٠٪ من مقاومة القطاع
> للعزم السالب عند وجه نفس الركيزة، وفي جميع الأحوال يجب ألا تقل مقاومة القطاع
> للعزم (الموجب أو السالب) في بحر الكمرة عن ربع أكبر مقاومة متناظرة عند وجه
> الركيزة.
> ج. تصمم جميع وصلات التراكب على أساس وصلات تراكب شد، مع توافر الاشتراطات التالية:
> ◆ التسليح العرضي للكمرة في منطقة الوصلة يتكون من كانتات مغلقة أو حلزونية.
> ◆ لا تزيد المسافة بين الكانات في منطقة وصلة التراكب على ربع العمق الفعال للكمرة
> أو ١٠٠ مم أيهما أقل.
> ◆ لا يسمح بعمل وصلة التراكب داخل منطقة اتصال الكمرة بالعمود، وكذلك في المناطق
> الحرجة.
> د. يتم حساب قوى القص القصوى بفرض توزيع عزوم الانحناء المحتملة بإشارتين مختلفتين
> عند نهايتي الكمرة (شكل ٦-٤٠) مع أخذ تأثير الأحمال الرأسية المصاحبة للزلازل في
> الاعتبار. **وتهمل مقاومة الخرسانة في القص** عند حساب المقاومة القصوى للكمرات في
> المناطق الحرجة **بلا اعتماد كليا على التسليح الجانبي** في مقاومة قوى القص
> التصميمية.
> هـ. توزع الكانات في المناطق الحرجة بحيث لا تبعد أول كانة أكثر من ٥٠ مم من وجه
> الركيزة، ولا تزيد المسافة بين الكانات على الأقل من: ربع عمق الكمرة · ثمانية أمثال
> قطر أصغر سيخ طولي في قطاع الكمرة عند استخدام صلب تسليح إجهاد خضوعه ٤٢٠ ن/مم²
> وستة أمثال قطر أصغر سيخ تسليح بالعمود عند استخدام صلب تسليح إجهاد خضوعه ٥٠٠
> ن/مم² · ٢٤ مرة قطر الكانة · **١٥٠ مم**
> و. لا تزيد المسافة بين الكانات في باقي طول الكمرة على نصف عمق الكمرة أو ٢٠٠ مم
> أيهما أقل.

**The width is 0.30 of the depth with a 250 mm floor, not 300 mm.** The 300 mm on
this page belongs to the column, in 6-8-2-3-2 (أ).

**The two grades differ on the critical-region spacing cap: 200 mm for limited
(6-8-2-2 د) and 150 mm for adequate (6-8-2-3-1 هـ).**

## 6-8-2-3-2, printed 6-87, PDF 280, offset +193

**A correction, recorded and not overwritten.** This batch first wrote the
column clause as `6-8-2-4`. The print numbers it `٦-٨-٢-٣-٢`, and the
Arabic-Indic digits run right to left on the line: read in visual order the
heading looks like `٢-٣-٢-٨-٦`, and that was read as 6-8-2-4. The chapter has
no 6-8-2-4: 6-8-2-3 runs from printed 6-86 to 6-89 and 6-8-3 «حوائط القص»
starts on 6-90. The number below is the printed one.

> أ. لا يقل أصغر بعد لقطاع العمود عن ٣٠٠ مم ويفضل ألا تقل نسبة البعد الأصغر إلى
> البعد الأكبر لقطاع العمود عن ٠.٤٠.
> ب. يجب ألا يقل بعد قطاع العمود في اتجاه طول الكمرة عن ٢٠ مثل قطر أكبر سيخ طولي
> ممتد من الكمرة عبر الوصلة.
> ج. إذا زادت قيمة الضغط المحوري في العمود عن ٠.٠٤A_g f_cu، يجب أن تحقق مقاومة
> العزوم القصوى لأعمدة الإطارات المتصلة بكمرات العلاقة التالية:
> ΣM_c ≥ 1.2 ΣM_g      Eq. [6-62]

## What the app does with the grade

- The grade **is** an input: `seismic_screen.dart:487` asks it whenever the system
  is moment frames, and `seismic_engine.dart:884-891` refuses to run without it.
- It reaches **R only**: `seismic_engine.dart:570-577`, adequate 7.0, limited 5.0,
  below 4.25. No other file reads `DuctilityLevel`.
- Beam detailing is not connected to it: `app_state.dart:818-830` holds a
  per-project `beamSeismic` word, and `beam_engine.dart:339` turns it into
  `seismicStirrupLimits`, which cites **6-8-2-2-3 only** (`beam_engine.dart:323`)
  — the limited rules — whatever grade was chosen.
- Columns have no seismic detailing at all: no occurrence of `6-8-2-2-3`,
  `6-8-2-3-1` or `6-8-2-3-2` in `column_engine.dart`, `column_guide.dart` or
  `column_screen.dart`.

So a frame declared **adequate** takes R = 7.0, the largest reduction in the
table, and is then detailed to the limited rules on its beams and to nothing on
its columns. On 6-8-2-1 the reduction belongs to a frame that complies with
6-8-2-3; a frame that complies with neither takes 85 % of the limited value,
4.25. **The number the app can defend today is 4.25, not 7.0 and not 5.0**, and
that is a reading of the clause, not arithmetic on it.

---

# The work list the detailing block names

Six items of 6-8-2-3-1 and 6-8-2-3-2 are not in the build, and they are a list of
work, not a gap in a report. Numbered as they were handed over, each with the
clause, the printed page and what is missing. Two of them change a number in the
design; the rest are detailing that lives on the drawing.

1. **6-8-2-3-1 (أ)**, printed 6-86 — the beam's width not less than 0.30 of its
   depth and not less than 250 mm. Not checked anywhere. The 300 mm on the beam
   sheet belongs to the column of 6-8-2-3-2 (أ).
2. **6-8-2-3-1 (ب)**, printed 6-86 — the positive capacity at the face of the
   support not less than 50 % of the negative, and in the span not less than a
   quarter of the largest face capacity.
3. **6-8-2-3-1 (ج)**, printed 6-86 — every lap a tension lap, closed links, the
   spacing not more than a quarter of the depth or 100 mm, and no lap inside the
   joint or the critical region.
4. **6-8-2-3-1 (د)**, printed 6-86 — **ignore the concrete's share in shear
   inside the critical regions.** The beam shear design takes the concrete share
   on every section, so this one changes a number.
5. **6-8-2-3-2 (ب)**, printed 6-87 — the column's depth along the beam not less
   than 20 times the largest bar running through the joint.
6. **6-8-2-3-2 (ج)**, printed 6-87 — the strong-column weak-beam check.
   `seismic_engine.dart:1753 jointCapacity` exists with its interface and its
   `null`-is-not-a-pass, and nothing calls it: the moments at a joint come from
   the frame analysis of 8-7-3-2-3, which the loads module does not run. The
   page says «مش منفّذ» until it does.

Two partial items are work as well: **6-8-2-3-1 (هـ)** caps the critical-region
spacing at 200 mm on an adequate beam where the clause asks 150 mm, and that
changes a number; and **6-8-2-3-2 (أ)** prints the 300 mm and the 0.40 ratio as
OK or REVIEW on the column sheet without refusing the section.

---

# The chapter 6 index, and the citations that follow it

The official index of chapter 6 puts `6-8-2` on the frames (`6-8-2-1` the
scope, then `6-8-2-2` to `6-8-2-3-3`) and `6-8-3` on the shear walls
(`6-8-3-1` the scope, `6-8-3-2` the dimensions). An older report that called
`6-8` duplicated in the index has been withdrawn: it read a `٢` for a `٣` in
one row, the same right-to-left trap that turned `٦-٨-٢-٣-٢` into 6-8-2-4 here.
The page settles it — printed 6-90 carries «٦-٨-٣ اشتراطات حوائط القص».

**The citations audited.** `seismic_engine.dart` carries eleven citations of
6-8-1 and 6-8-2-x — six of 6-8-2-1, three of 6-8-2-3, two of 6-8-2-3-2 — and
**not one of 6-8-3**: every one of them is about a frame, so none is flipped.
The rest of the seismic module follows: `seismic_card.dart` three,
`seismic_screen.dart` six, `report/seismic_pdf.dart` one, `seismic_detailing.dart`
fourteen, all frames. The shear walls' own citations (`6-8-3-1 (ب)`, `6-8-3-2`,
`6-8-3-4`, `6-8-3-5`) sit in `walls_engine.dart`, `wall_engine.dart` and
`wall_guide.dart`, which is where they belong.

**`6-8-2-4` is not in the index.** It is not a clause of the chapter at all, so
the number that stood in `seismic_engine.dart` was a misreading and not an
unnumbered clause; it is now `6-8-2-3-2` there. The string survives in one place
only: the comment in `seismic_detailing.dart` that records how it was read, so
the next reader meets the mistake with its correction instead of meeting the
mistake alone.

---

# The walls engine's citations, audited the same way

`walls_engine.dart` holds 134 occurrences of a `6-x` string, and most of them
are not clause numbers: 41 are page references written `p.6-…` or `ص.6-…`, 34
are equation numbers (6-54 to 6-65), 11 are table numbers (6-13, 6-14), 3 are
figure numbers (6-42), and the rest are clauses.

**The clause numbers, by subject:**
- The wall chapter and its branches: `6-5`, `6-5-1`, `6-5-2-1-1`, `6-5-2-1-2`
  with `-ج`, `6-5-2-2` and `6-5-2-2-1-2`, `6-5-3`. All walls.
- The seismic walls: `6-8-3-1 (ب)`, `6-8-3-2`, `6-8-3-4`, `6-8-3-5`. All
  walls, which is what the index says 6-8-3 is.
- The scope of the seismic chapter: `6-8`, `6-8-1`, `6-8-1-1`. Correct: 6-8-1
  is the scope, and the engine uses it the way the print does, to nest 6-5
  inside 6-8.
- Two cross-references, both labelled as such and neither applied as a wall
  rule: `6-4-4` to `6-4-6`, the column section a wall is designed as on the
  general route, and `6-9-5` «تصميم الوصلات ومناطق الارتكاز», cited for what it
  is with the note that the 1.25 lambda is not in it.
- `6-8-2-3` appears once, and only as the home of an old wrong citation that
  the comment is explaining. `6-8-4-1` appears once, as the paper's visual
  order for `6-8-3-4` — the same right-to-left reversal the chapter's own
  page prints, recorded rather than corrected.

**Verdict: no citation is flipped.** Every applied rule cites a wall clause;
the frames clauses that appear do so as history or as an explicit
cross-reference.

**Not in the index yet, so undetermined and not wrong:** `6-8-3-4` and
`6-8-3-5`. The print places them on 6-92 and 6-93 — the engine's own comments
say so, and the readings here put 6-8-3-6 and 6-8-3-7 on 6-93. Their paper
twins are `6-8-4-1` and `6-8-4-3`. The sub-clauses of `6-9-5` are still marked
pending in the register, so the joint clause is read at its top level only.

---

# `ribbed_slab.dart` and `slab_deflection.dart`, and the clause 4-3-4 that is not there

**`ribbed_slab.dart`.** Ten clause citations, all slabs: `6-2-1-1-1` (p.6-3),
`6-2-1-2-3`, `6-2-1-5-2` (p.6-9), `6-2-2` (p.6-5), `6-2-2-1` (p.6-14),
`6-2-2-2`, `6-2-2-3`, `6-2-2-4`, `6-2-3` (p.6-15), and `4-2-5-4-1` for the
development length. One anchor was checked on the page: printed 6-14 (PDF 205)
carries the heading **Hollow Block Slabs** with Eq (6-14) and (6-15), which is
what the file says is there. The rest wait on the chapter 6 index: undetermined,
not wrong.

**`slab_deflection.dart`.** Two clause citations: `4-3-1-3-2` (p.4-66), which is
the reading in this file and is right, and **`4-3-4` (p.4-60), which the print
does not carry.**

**Clause 4-3-4.** Three files cite it, for three different subjects:
- `beam_engine.dart:294` — «cl 4-3-4, torsion»
- `layout_engine.dart:309` — «the effective moment of inertia of cl. 4-3-4»
- `slab_deflection.dart:8` — «cl. 4-3-4 (p. 4-60), the creep factor»

Printed 4-60 (PDF 140), read whole at 130 dpi and its headings at 300 dpi,
carries 4-3 «حالات حدود التشغيل», 4-3-1 «حالات حدود التشكل والترخيم», then
4-3-1-1, 4-3-1-2 and 4-3-1-2-1 «حساب الترخيم اللحظي» with Eq [4-70]:

> I_e = (M_cr/M_a)³ I_g + [1 − (M_cr/M_a)³] I_cr        Eq. [4-70]

So the effective moment of inertia is **4-3-1-1-1** (p.4-60, Eq [4-70] — the
number the chapter 4 index gives, after this note first wrote it as 4-3-1-2-1 by
reversing the printed groups), the long-term factor is **4-3-1-1-2** (p.4-62,
Eq [4-73]), the limits are **4-3-1-2** (p.4-63), and 4-3-4 appears nowhere on
the page. At most one of the three
citations could be right and none of them matches what the page prints: the
first names a subject (torsion) that is not on 4-60 at all and whose number is
undetermined here, the second is one level and one branch away from the number
the equation carries, and the third points at a page whose clause is 4-3-1.

This is the class of error the walls engine's note describes: a real-looking
number on the wrong subject, in three files at once, each of which reads as
verified on its own.

---

# `walls_engine.dart` on the page: five anchors read

The audit above judged the citations by their subject. This is the same file
checked against the print, one anchor per claim, each read from a 300 dpi crop
of that line.

**6-8-1, printed 6-78, PDF 269.** The page carries «الاشتراطات الخاصة لمقاومة
أحمال الزلازل» and «عام» — the opening of the seismic chapter's general
requirements. The file cites 6-8-1 and 6-8-1-1 on p.6-78, which is where they
are.

**6-5-2-1, printed 6-59 and 6-60, PDF 250 and 251.** PDF 251 carries Eq [6-54]
with its two branches, k = 1.5 − H/L_f2 for 0.5 ≤ H/L_f2 ≤ 1.0 and
k = 1/(1 + (H/L_f2)²) above 1.0 — the equation the file names, on the page it
names.

**6-8-3-1, printed 6-90, PDF 283.** The page carries the scope text «… استخدام
التوصيات الواردة في البند (٦-٥) إلا في الحدود المذكورة في هذا البند», which is
exactly the nesting the file describes: the provisions of 6-5 may be used only
within the limits of 6-8. The same page still carries the tail of 6-8-2's
definitions at the top, which is why a heading crop at the top of the page reads
as a frames page.

**6-8-3-2 and figure 6-42, printed 6-91, PDF 284.** The figure is captioned
«شكل (٦-٤٢) أقل سمك لقطاعات الحوائط في المنطقة الحرجة (مسقط أفقي)» and carries
`bw ≥ hu/10` and `thu/10` — the 0.1 × clear height floor the file implements.
The clause is 6-8-3-2 as the file says; the **figure is on 6-91, not 6-90** as
its comment has it, and that is a page correction, not a flipped clause.

**6-8-3-3, printed 6-91, PDF 284.** «٣-٣-٨-٦ تسليح حوائط القص» — the shear-wall
reinforcement clause, found on the page and not yet in this file's readings.

**Verdict on the page check:** the wall clauses the engine applies are where it
says they are. One page number is one off (figure 6-42 is on 6-91), and one
clause that the readings did not have (6-8-3-3) is now located.

---

# Ninth batch: 6-8-3-3, the shear wall's reinforcement

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 6-8-3-3 | 6-91 | 284 | +193 |

Read from crops of the page at 300 dpi. The page's own top still carries the
tail of 6-8-2's definitions, and figure (6-42) sits above this clause: a heading
crop of the top of the page reads as a frames page, which is how this clause was
missed on the first pass.

## 6-8-3-3, printed 6-91, PDF 284, offset +193

> ٦-٨-٣-٣ تسليح حوائط القص
>
> يجب وضع صلب التسليح في الحائط على هيئة شبكتين على وجهي الحائط وتحدد التسليح
> الرأسي والأفقي الموزع طبقاً للبندين (٦-٨-٣-٣-١)، (٦-٨-٣-٣-٢) ويتم تركيز صلب
> تسليح رأسي طبقاً للبند (٦-٨-٣-٣-٣).

**6-8-3-3-1 التسليح الرأسي الموزع**

> أ. أدنى نسبة للتسليح الرأسي الكلى الموزع بالوجهين تساوى ٠٫٢٥٪.
> ب. لا يقل قطر أسياخ التسليح المستخدمة عن ١٠ مم ولا تزيد المسافة بين الأسياخ
> الرأسية على ٢٠٠ مم.

**6-8-3-3-2 التسليح الأفقي الموزع**

> أ. أدنى نسبة للتسليح الأفقي الكلى الموزع تساوى ٠٫٢٥٪.
> ب. لا يقل قطر أسياخ التسليح المستخدمة عن ١٠ مم ولا تزيد المسافة بين الأسياخ
> الأفقية على ٢٠٠ مم.
> ج. إذا كانت مساحة صلب التسليح الرأسي الموزع أكبر من ١٪ من مساحة القطاع، يضاف
> للتسليح الأفقي كانتات حباية مغلقة لا يقل قطرها عن ٨ مم أو ٠٫٢٥ من قطر أسياخ
> التسليح الرأسي أيهما أكبر لربط التسليح الرأسي والأفقي معاً على جانبي الحائط
> مخترقاً سمك الحائط بواقع أربع نقاط على الأقل في المتر المسطح.

**6-8-3-3-3 التسليح الرأسي المركز**

> أ. يتم تركيز صلب تسليح رأسي في كل نهاية من نهايات الحائط وكذلك في الأركان
> وأماكن تقاطعات الحوائط مع بعضها البعض كما هو موضح بشكل (٦-٤٣).

**What this adds to the inventory.** The seismic wall's reinforcement has its own
floors — 0.25 % each way, 10 mm bars, 200 mm spacing, and the tie rule of
6-8-3-3-2 (ج) — and the walls engine carries none of them: it designs the wall
through 6-5-2-1 and never cites 6-8-3-3. A wall designed on the general route
and checked against 6-5 alone is a wall whose seismic minimums were never
compared.

---

# Tenth batch: 6-8-3-4 and 6-8-3-5, the wall's bending and shear

Both are on printed 6-92 (PDF 285, offset +193), below figure (6-43). They are
the two clauses `walls_engine.dart` cites as `6-8-3-4` and `6-8-3-5` and which
the index had not yet listed — the page settles both, and it also settles the
file's note that the paper's `٦-٨-٤-٣` is the tree's `6-8-3-5`.

## 6-8-3-4, printed 6-92, PDF 285, offset +193

«٦-٨-٣-٤ مقاومة الانحناء لجوائط القص»

> أ. يتم تصميم مقاومة الانحناء لجوائط القص باستخدام طريقة الحد الأقصى للمقاومة
> طبقاً للبند (٤-٢-١).
> ب. يتم تحديد مقاومة الانحناء لجوائط القص بالأخذ في الاعتبار كل من صلب التسليح
> الرأسي الموزع وصلب التسليح الرأسي المركز.
> ج. يجب التأكد من أن المقاومة القصوى للانحناء لقطاع حائط القص لا تقل عن القيمة
> الأكبر من مقاومة الشد للقطاع أو العزم القصوى المعرض لها القطاع.

## 6-8-3-5, printed 6-92, PDF 285, offset +193

«٦-٨-٣-٥ مقاومة القص لحوائط القص»

> أ. يتم تحديد الحد الأقصى لإجهادات القص القصوى للحائط باستخدام المعادلة الآتية:
>
> q_umax = 0.9 α_c √(f_cu/γ_c) + μ_st f_y/γ_s  ≤  0.55 √(f_cu/γ_c)   Eq. [6-65]

**Two notes for whoever owns the wall engine.** The bending clause sends the
design to **4-2-1**, the chapter's own maximum-strength flexure — not to the
column route of 6-4 that the engine takes for a wall on the general path, and
6-8-3-4 (ب) requires the distributed vertical steel to count in the resistance.
The shear clause is the equation the file already implements, and its left-hand
term is a stress (`q_umax`), which is the unit the file's comment records.

# Eleventh batch: the four numbers, read at 600 dpi

The four clause strings left open at the last check were `4-3-1-1-1`, `4-3-1-2-1`,
`4-3-1-3-1` and `4-2-5-4-1`. Three are clauses and are read below. The fourth is
not a clause: it is one of the other three with its groups reversed.

## 4-3-1-1-1, printed 4-60, PDF 140, offset +80

Read at 600 dpi down PDF 140, the headings come in this order:

- «٤-٣ حالات حدود التشغيل» — Serviceability Limit States
- «٤-٣-١ حالات حدود التشكل والترخيم (سهم الانحناء)» — Deformation and Deflection Limit States
- «٤-٣-١-١ حساب التشكل والترخيم»
- «٤-٣-١-١-١ حساب الترخيم اللحظي» — Immediate Deflection

The last heading sits directly above the clause body and Eq [4-70], the Ie
expression. So 4-3-1-1-1 is the immediate-deflection clause, and it is on printed
4-60. Its body line was not read at 400 dpi or more in this pass, so no part of
the body is quoted here: what is read, and what is recorded, is the number and its
subject.

The groups on the page run right to left; read in that direction they are ٤-٣,
٤-٣-١, ٤-٣-١-١, ٤-٣-١-١-١. Five groups, all digits — the branch the earlier answer
called "digits to five levels". That is now printed evidence, not a rule.

## 4-3-1-2-1: a reversal, not a clause

`4-3-1-2-1` is what 4-3-1-1-1 was written as when the printed groups were reversed
and the result taken for a fact; the record of that mistake is in
`docs/notes/work-rules.md`. `tool/chapter4-verified.tsv` and
`tool/clause-index-ch4.tsv` carry 4-3-1-1-1 and do not carry 4-3-1-2-1. Nothing is
recorded under 4-3-1-2-1.

## 4-2-5-4-1, printed 4-57 and 4-58, PDF 137 and 138, offset +80

Heads on PDF 137: «٤-٢-٥-٤ وصل أسياخ التسليح» (Reinforcement Splices), then
«٤-٢-٥-٤-١ الوصلات بالتراكب» (Lap Splices). The clause runs over the page break.
Its items, read at 600 dpi:

- أ, p.4-57: the axes of any two lapped bars not more than 150 mm apart, or 20 % of the lap length, whichever is less.
- ب, p.4-57: a tension lap is L_b, and the axes of the laps at least 1.3 lap lengths apart.
- ج, p.4-58: «…في الشد في حالة ما إذا كانت مساحة الأسياخ في القطاع أقل من ضعف مساحة الأسياخ الموصولة في القطاع تزيد عن ٥٠ % من مساحة الأسياخ عند هذا القطاع.» The lap is 1.3 L_b where the steel at the section is under twice what is required, or where more than 50 % of the bars are spliced there.
- د, p.4-58: «يمكن وصل جميع الأسياخ في الضغط عند قطاع معين ويؤخذ طول وصلة التراكب في الضغط مساوياً لطول التماسك L_b في الضغط.»
- ذ, p.4-58: «يؤخذ طول وصلة التراكب في الضغط مساوياً للطول الأكبر من طول وصلة التراكب في الشد أو الطول (0.13f_y-24) d_b وذلك في حالة استخدام اسياخ تسليح ذات اجهادات خضوع اكبر من ٤٢٠ ن/مم².»
- هـ, p.4-58: «لا يسمح بعمل وصلات التراكب في العناصر المعرضة لشد محوري بل يجب أن يكون وصل الأسياخ في هذه العناصر بواسطة اللحام أو الوصلات الميكانيكية على أن تكون بالتبادل وعلى مسافة بين الوصلات لا تقل عن ٧٥٠ مم مع استيفاء اشتراطات بند (٤-٢-٥-٤-٢).»

Item هـ is a prohibition, not a length: in a member under axial tension no lap
satisfies it by being longer. The 750 mm is read at 600 dpi.

The bracketed expression in ذ is recorded as the crop shows it, «(0.13f_y-24) d_b»,
with its decimal point and exponent too small to settle at this resolution. It is
not tidied into 0.13 f_y d_b here; a reader who needs that number should read it
again from a better scan.

## 4-3-1-3-1, printed 4-64 and 4-65, PDF 144 and 145, offset +80

Read at 600 dpi on PDF 144, the two headings are:

- «٤-٣-١-٣ نسبة البحر الخالص إلى العمق الكلى لما لم يتم حساب الترخيم»
- «٤-٣-١-٣-١ الكمرات والبلاطات ذات الاتجاه الواحد والكابولى»

So 4-3-1-3-1 is the one-way beam, one-way slab and cantilever clause, and it is
printed 4-64. Item أ there lets the deflection calculation be dropped for ordinary
buildings not exposed to vibration, where the clear span does not exceed 2 m, the
live load does not exceed 5 kN/m², and the span-to-depth ratio does not exceed the
values of Table (4-10) — provided the requirements of (6-2-6) for slabs and (6-3-6)
for beams are also met.

The clause continues on printed 4-65 (PDF 145): Table (4-10), the l/h ratios, and
item ب. Read at 600 dpi, item ب ends:

> …فى حالة استخدام صلب من نوعيات أخرى لا يزيد إجهاد الخضوع عن ٥٠٠ ن/مم² فيتم قسمة القيم الموضحة بالجدول على المعامل المعطى بالمعادلة (٤-٨١). ويجب حساب الترخيم فى العناصر بطريقة دقيقة فى حالة إستخدام حديد تسليح ذو إجهاد خضوع أكبر من ٥٠٠ ن/مم².

Eq [4-81] on that page is 0.40 + f_y/700. The operation the clause prints is
«قسمة» — divide the table's values by that factor — and that is the direction
`layout_engine.dart` records at line 284 and implements at line 1909.

# The chapter 6 negative, checked at 600 dpi

The claim that the chapter has no `6-8-2-4` was made from pages looked at at
150 dpi. Under the rule that a negative verdict needs the resolution of a
positive one, it was re-read at 600 dpi on the two pages that carry the answer.

- Printed 6-89, PDF 282, offset +193: «٦-٨-٢-٣-٣ وصلات الكمرات والأعمدة للإطارات ذات المطاولة…» — the joints clause, the last of the 6-8-2 series, with Eq [6-63a] and [6-63b] and the l_dh of Eq [6-64] following it.
- Printed 6-90, PDF 283, offset +193: the page opens with the tail of that clause's symbol definitions and figure (6-41), and then carries «٦-٨-٣ اشتراطات حوائط القص», followed by «٦-٨-٣-١ المجال» and «٦-٨-٣-٢ الأبعاد الخرسانية».

So 6-8-2 ends at 6-8-2-3-3 and 6-8-3 begins on the next page. A 6-8-2-4 would
have to sit between 6-8-2-3-3 and 6-8-3, and there is no page between them.
**The negative stands, and it is now a 600 dpi verdict rather than a 150 dpi one.**
The page-level calls around 6-90 and 6-91 also stand: 6-90 is two subjects in one
page, the tail of the frames clause above and the shear walls below.

# Twelfth batch: the three the next steps name, and the reversed-citation audit

## The reversed citation is in the notes, not in the code

`4-3-1-2-1` does not occur in the app. A full scan of every `.dart` file under
`apps/mobile_app` finds **zero** occurrences, and it does not occur in
`tool/citations.txt` either. The string exists in two files, both of them notes:
`docs/notes/work-rules.md` (the record of the mistake) and this file. So no code
ever cited the reversed number; the reversal was made here, in the reading record,
and carried forward as though it were a citation.

The same scan, run for the pattern itself — any clause string whose group-reversed
form is also present — returns one pair in `lib/`, and it is the deliberate one:
`seismic_detailing.dart:195` carries `٦-٨-٢-٣-٢` and line 197 the visual-order
`٢-٣-٢-٨-٦` beside it, in the comment that records how the number was once
misread. No other reversed pair is cited in the app.

The ten five-group chapter 4 strings that the app does cite, with their first
location: `4-2-1-2-ج` (2, `read_clauses.dart`), `4-2-5-1-ج` (8,
`footing_engine.dart`), `4-2-5-3-1` (13, `l10n.dart`), `4-2-5-4-1` (15,
`bar_schedules.dart`), `4-2-5-4-ج` (2, `portal_frame_engine.dart`), `4-3-1-1-2`
(2, `read_clauses.dart`), `4-3-1-3-1` (2, `layout_engine.dart`), `4-3-1-3-2`
(23, `layout_engine.dart`), `4-3-1-3-4` (1, a test), `4-3-1-5-2` (5, a test).
None of them is a reversal of another.

## 6-8-2-3-2, printed 6-87, PDF 280, offset +193

Read at 600 dpi, the heading is «٦-٨-٢-٣-٢ أعمدة الإطارات ذات المطاولة الكافية»,
and item أ under it reads «لا يقل أصغر بعد لقطاع العمود عن ٣٠٠ مم ويفضل ألا تقل
نسبة البعد الأصغر إلى البعد الأكبر لقطاع العمود عن ٠.٤٠.»

The walls agent's line that says the clause is «غير محددة في الفهرس» is a fact
about the index, which is still being built. The clause itself is on printed 6-87
and is read above; that is what the line can be answered with until the index
catches up.

## 4-3-1-3-2, printed 4-66, PDF 146, offset +80

Read at 600 dpi, the heading is «٤-٣-١-٣-٢ حالة البلاطات ذات الاتجاهين المرتكزة
على كمرات جاسئة». The body starts «يمكن الاستغناء عن حساب الترخيم للبلاطات ذات
الاتجاهين في المبانى العادية لأحمال منتظمة وغير ثقيلة ولا يزيد الحمل الحي بها عن
٥ كن/م²…» and sends the thickness to the values of Eq (4-82). This is the two-way
route `layout_engine.dart` records that it does not take.

## 6-5-3, printed 6-63, PDF 254, offset +191

Heading re-read at 600 dpi: «٦-٥-٣ الحوائط الخرسانية التي تعتبر في حكم غير
المسلحة», with the body beginning «يشمل ذلك حوائط خرسانية نسب التسليح بها لا تنفي
بالشروط الواردة فى البنود السابقة…». The sub-clauses recorded earlier stand.

# Thirteenth batch: 6-8-2-3 read to its end, printed 6-88 and 6-89

The clause was recorded up to 6-87. The rest is on printed 6-88 (PDF 281,
offset +193) and 6-89 (PDF 282, offset +193), and it changes three things: the
column of an adequate frame carries items (د) to (ك) that nobody had written
down, the capacity shear has its own figure with its own factor, and 6-8-2-3
has a third sub-clause, 6-8-2-3-3, on the joints.

## Printed 6-88, PDF 281: the capacity shear, and one item

Figure (6-40) «حساب قوى التصميم القصوى في الكمرات والأعمدة بالإطارات ذات
المطاولية الكافية» gives the design shear from the probable moments:

> Q_e = (M_pr1 + M_pr2)/L_c ± w_u* L_c / 2      for the beam
> Q_e3,4 = (M_pr3 + M_pr4)/h_o                   for the column
> w_u* هو الحمل الأقصى المناظر لحالة تحميل تأخذ تأثير الزلزال في الاعتبار.
> M_pr هو العزم المحتمل عند تكون مفصلية لدنة ويساوي ١٫٢٥ العزم الأقصى مقاومة
> للقطاع على أساس معامل خفض مقاومة مناسب طبقاً للبند (٣-٢-١-١-٢).

Then item (د) of 6-8-2-3-2:

> د. يجب ألا تقل نسبة تسليح العمود عن ١٪.

## Printed 6-89, PDF 282: items (هـ) to (ك), and 6-8-2-3-3

> هـ. في حالة عمل وصلات التراكب تكون في النصف الأوسط من ارتفاع العمود (شكل ٦-٧-ب).
> و. يجب أن تصمم وصلات التراكب على أساس وصلات تراكب شد.
> ز. يُسمح بعمل وصلات لحام أو وصلات ميكانيكية عند أي قطاع خارج المناطق الحرجة
> بشرط استيفاء البند (٤-٥-٢-٢)، كما يجب استيفاء وصلات اللحام لمتطلبات المواصفات
> القياسية.
> ح. يجب أن تستمر كانات العمود داخل منطقة اتصال العمود بالكمرة ويتم تحديد مساحة
> مقطع الكانة طبقاً لما هو وارد بالمعادلتين (٦-٦٣-a)، (٦-٦٣-b).
> ط. تحسب قوى القص التصميمية القصوى بالأعمدة بفرض تولد عزوم الانحناء المحتملة في
> اتجاهين متضادين عند نهايتي العمود (شكل ٦-٤٠). يتم حساب العزوم باستخدام قيمة
> الحمل المحوري الذي يعطي أكبر مقاومة للعزوم. ويُهمل مقاومة الخرسانة في القص عند
> حساب المقاومة القصوى للأعمدة في المناطق الحرجة ويتم الاعتماد كلياً على التسليح
> الجانبي في مقاومة قوى القص التصميمية في حالة ما إذا كانت قوة الضغط المحورية
> القصوى في حالة التحميل المتضمنة أحمال الزلازل أقل عن ٠٫٠٥ A_c f_cu.
> ي. يجب ألا تزيد المسافة بين الكانات على s_o وذلك في المناطق الحرجة، حيث s_o تساوي
> القيمة الأصغر مما يلي كما هو موضح بشكل (٦-٣٧-ب):
>   ♦ ثمانية أمثال قطر أصغر سيخ تسليح بالعمود
>   ♦ ٢٤ مثل قطر كانة العمود
>   ♦ نصف أصغر بعد لقطاع العمود
>   ♦ ١٥٠ مم
> كما يجب وضع أول كانة على مسافة s_o/2 من وجه اتصال العمود بالكمرة، ولا تزيد
> المسافة بين الكانات في باقي ارتفاع العمود على ضعف s_o وبحد أقصى ٢٠٠ مم.
> ك. يجب أن يحتوي العمود على ثلاثة أسياة طولية على الأقل في كل وجه.

### 6-8-2-3-3 «وصلات الكمرات والأعمدة للإطارات ذات المطاولية الكافية», printed 6-89

> أ. يتم استيفاء المتطلبات الواردة بالبند ٦-٦-٢ على أن يتم حساب قوى القص باستخدام
> معامل تكبير الاجهاد في صلب التسليح (λ = ١٫٢٥) ومعامل درجة الإحاطة للوصلة k_j
> للوصلات نوع (أ) الوارد بجدول رقم (٦-١٥).
> ب. يجب أن تستمر كانات العمود داخل منطقة اتصال العمود بالكمرة مع مراعاة ما هو وارد
> بالبند ٦-٨-٢-٣-٢ كما يجب ألا تقل مساحة مقطع الكانات A_st عن الأكبر من القيمتين
> الناتجة من كل من المعادلتين التاليتين:
> A_st = 0.313 (s y_1 (f_cu/γ_c)) / (f_yst/γ_s) [A_g/A_k − 1]   Eq. [6-63a]
> A_st = 0.1 (s y_1 (f_cu/γ_c)) / (f_yst/γ_s)                    Eq. [6-63b]
> حيث: A_g = المساحة الكلية لقطاع العمود عند الوصلة.

## The two thresholds that look alike and are not

Item (ج) of 6-8-2-3-2 asks for the strong-column sum where the compression
exceeds **0.04 A_g f_cu**, and A_g is the gross section. Item (ط) drops the
concrete's share of the shear where the compression is below **0.05 A_c f_cu**,
and A_c is the concrete area. Two different numbers, two different areas, two
different questions: a column between 0.04 and 0.05 of its capacity is sent to
the moment sum and keeps its concrete in shear. A build that uses one constant
for both is wrong on one of them.

`SeismicActions.jointCapacity` uses 0.04 and A_g, which is item (ج), and its
test names the gross area for that reason. Item (ط) is a separate check and is
not in the build.

## What this adds to the detailing inventory

6-8-2-3-2 is not three items; it is eleven, and four of them are numbers a
build can check: (د) the 1 % minimum, (ي) the four-way s_o, (ك) the three bars a
face, and (ط) the shear with the concrete dropped. 6-8-2-3-3 adds the joint
hoops of Eqs [6-63a]/[6-63b], which are the same equations item (ح) points at.

# Fourteenth batch: 6-8-2-2-3, printed 6-84, PDF 277, offset +193

The limited frame's column clause, read at 600 dpi on the page its heading is
on. The heading is «٦-٨-٢-٢-٣ أعمدة الإطارات ذات المطاولية المحدودة».

> أ. يجب ألا تزيد المسافة بين الكانات على (s_o) وذلك في المناطق الحرجة، حيث
> (s_o) تساوي القيمة الأصغر مما يلي كما هو موضح بشكل (٦-٧-أ):
>   ♦ ثمانية أمثال قطر أصغر سيخ تسليح بالعمود عند استخدام صلب تسليح إجهاد
>     خضوعه ٤٢٠ ن/مم² و
>   ♦ ٦ أمثال قطر أصغر سيخ تسليح بالعمود عند استخدام صلب تسليح إجهاد خضوعه
>     ٥٠٠ ن/مم²
>   ♦ ٢٤ مثل قطر كانة العمود
>   ♦ نصف أصغر بعد لقطاع العمود
>   ♦ ١٥٠ مم
> كما يجب وضع أول كانة على مسافة s_o/2 من وجه اتصال العمود بالكمرة، ولا تزيد
> المسافة بين الكانات في باقي ارتفاع العمود على ضعف s_o وبحد أقصى ٢٠٠ مم.
> ب. يجب أن يحتوي العمود على ثلاثة أسياة طولية على الأقل في كل وجه.
> ج. تحسب قوى القص التصميمية القصوى بالأعمدة بفرض تولد عزوم الانحناء القصوى في
> اتجاهين متضادين عند نهايتي العمود (شكل ٦-٣٩). يتم حساب العزوم باستخدام قيمة
> الحمل المحوري الذي يعطي أكبر مقاومة للعزوم.

## The 420 and 500 in the first two bullets are steel grades, not millimetres

The reading carried in `seismic_detailing.dart` wrote this item as
«≤ ٨d_b (٤٢٠) أو ٦d_b (٥٠٠)», which reads as two millimetre limits. They are the
yield stress of the steel: 8 d_b for 420 N/mm2 and 6 d_b for 500. There is no row
for a 400 steel, and a build that picked one of the two for a 400 bar would be
applying another steel's number. `limitedColumnChecks` therefore answers
`notComputed` on any f_y other than 420 or 500, and names the reason.

## The two clauses, side by side

| | 6-8-2-2-3 (limited), 6-84 | 6-8-2-3-2 (adequate), 6-87 |
|---|---|---|
| first row of s_o | 8 d_b at 420, 6 d_b at 500 | 8 d_b, no grade condition |
| second | 24 d_b_link | 24 d_b_link |
| third | half the least side | half the least side |
| fourth | 150 mm | 150 mm |
| rest of the height | 2 s_o, max 200 mm | 2 s_o, max 200 mm |
| bars a face | 3 (ب) | 3 (ك) |
| strong column | not in this clause | ΣM_c ≥ 1.2 ΣM_g above 0.04 A_g f_cu (ج) |
| minimum steel | not in this clause | 1 % (د) |

So the limited column has no strong-column rule and no 1 % minimum, and its
s_o is tighter on 500 steel and identical otherwise. A build that gave both
grades one set of numbers would be wrong on the adequate side's (ج) and (د) and
wrong on the limited side's 420/500 row.

## ECP 203/2025 chapter 4 pages read while looking for the crack limit

PDF 81 = printed 4-1 (chapter opening, offset +80 confirmed at the chapter first page).
PDF 110..113 = 4-30..4-33: column and footing reinforcement, figures 6-40/6-41, shear friction 4-2-6-4 with Eq 4-54.
PDF 118..121 = 4-38..4-41: bond and anchorage 4-2-6, development length, the 1.3 factor.
PDF 134..137 = 4-54..4-57: development of flexural reinforcement 4-2-6-4 with Eq 4-60, lap splices 4-2-6-5, figures 4-62/4-63.
Not found yet: the serviceability section and its crack-width limit; chapter 4 runs past 4-57. No crack limit is quoted from memory; the engine prints - until the clause is read.

## The modulus of elasticity — Eq [2-1], p.2-23 (PDF 51), «معايير المرونة» (read 26 Dec 2026)

**The citation is the page and the equation, not the clause number.** Three
readings of that line have given three different numbers - 2-3-2-1-3, 2-3-2-3-1,
and 2-3-3-1 in a note from 11 December - because the numbers on that page are
written as adjacent parts and their visual order is reversed in a right-to-left
line. A citation that three readers spell three ways is not evidence. The page,
the heading and the equation are, and they are the same for all three.

**Page.** p.2-23, PDF 51, offset +28 across chapter two. The chapter title at
the head of the page reads «الباب الثاني - مواد وخلطات الخرسانة», and the
footer's two groups are ٢٣-٢.

**As printed.** بند ٢-٣-٢-٣-١ «معايير المرونة»:

> يُؤخذ معاير المرونة من العلاقة التقريبية التالية:
> **E_c = 4400 √f_cu**   — Eq [2-1]

and, in the same clause, ٢-٣-٢-٣-٢ «نسبة التشكل العرضي للخرسانة (نسبة بواسون ν)»:
ν = 0.20 for uncracked concrete (Eq [2-2-a]) and ν = 0.00 for cracked concrete
(Eq [2-2-b]).

**What the app does with it.** `lib/ec_modulus.dart` computes `ecMpa` from this
equation and the two Poisson ratios, which is what removed the footing's
«Ec has no source» refusal. Before this row the clause was cited in three files
and read in none.

**How it was read.** Page image at 600 dpi from the print named above; the
footer was checked against the chapter title rather than against the
neighbouring page's number, which is the mistake this file records twice.

## Chapter four, the crack-width pages: 4-66 to 4-70 (read 26 Dec 2026)

The offset is +80 in this run and the footers are printed «<page>-٤», so the
number on the right of the dash is the chapter. Read one page at a time against
its own content, not against its neighbour's number: two of the five were first
placed wrongly by reading the dash backwards, and one citation was reported
wrong on that misreading before the pages were opened again.

| printed | PDF | what is on it |
| --- | --- | --- |
| 4-66 | 146 | the crack-width section's own pages: ٢-٣-٤-٢-٣ «أسس اختيار العوامل التي تؤثر على التحكم في التشريخ» heading, and the run that 4-83 to 4-85 sit in |
| 4-67 | 147 | **Eq [4-83]** w_k = beta s_rm eps_sm, **[4-84]** s_rm = 50 + 0.25 k1 k2 (phi/rho_r), **[4-85]** eps_srm = (sigma_s/Es)(1 - beta1 beta2 (f_sr/f_s)^2) |
| 4-68 | 148 | **جدول (11-4)** the four exposure classes and what each one covers; no numbered equation |
| 4-69 | 149 | **جدول (12-4)** w_kmax = 0.30 / 0.20 / 0.15 / 0.10 for classes 1 to 4, and the definitions of phi, beta, beta1, beta2, k1 and k; no numbered equation |
| 4-70 | 150 | **Eq [4-86]** k2 = (eps1 + eps2) / (2 eps1), with rho_r = As/Acef and the strain definitions under it; then 2. on intrinsic imposed deformation |

**Two consequences for the code.** `element_checks.dart:661` cites [4-86] on
p.4-70 and that is right - the equation is there, and it is the k2 the crack
width reads. And the four w_kmax limits the crack check uses, 0.30 / 0.20 /
0.15 / 0.10, are جدول (12-4) on p.4-69, not a table on p.4-70.
