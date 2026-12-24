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

**The offset is not constant in this scan.** Measured on the footers:
PDF 105 = printed 4-25 (+80), 140 = 4-60 (+80), 142 = 4-62 (+80), 146 = 4-66
(+80), 272 = 6-81 (+191), 279 = 6-86 (+193), 280 = 6-87 (+193). The jump between
chapter 4 and chapter 6 is not a formula; each row below carries the offset of
its own page.

| clause | printed | PDF | offset |
| --- | --- | --- | --- |
| 4-2-2-3 | 4-25 | 105 | +80 |
| 4-3-1-3 | 4-60 | 140 | +80 |
| 4-3-1-3-1-2 | 4-62 | 142 | +80 |
| 4-3-1-3-2 | 4-66 | 146 | +80 |
| 6-8-2-1 | 6-81 | 272 | +191 |
| 6-8-2-3 | 6-86 | 279 | +193 |
| 6-8-2-4 | 6-87 | 280 | +193 |

## 4-2-2-3, printed 4-25, PDF 105

Heading as printed: «٤-٢-٢-٣ القص الثاقب / Punching Shear», and its item 1:

> يتم مقاومة القص الثاقب في البلاطات والقواعد وفقا لما يلي:
> أ. بواسطة الخرسانة فقط وبدون مشاركة من صلب التسليح. وينطبق هذا البند على جميع أنواع
> البلاطات المصمطة والبلاطات المسطحة ذات السمك أقل من ٢٥٠ مم عند القطاع الحر في القص الثاقب.

## 4-3-1-3, printed 4-60, PDF 140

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

## 4-3-1-3-1-2, printed 4-62, PDF 142

Heading as printed: «٤-٣-١-٣-١-٢ زيادة مقدار الترخيم مع الزمن / Long-term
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

## 6-8-2-4, printed 6-87, PDF 280

Heading as printed: «٦-٨-٢-٤ أعمدة الإطارات ذات المطاولية الكافية», with:

> أ. لا يقل أصغر بعد لقطاع العمود عن ٣٠٠ مم ويفضل ألا تقل نسبة البعد الأصغر إلى البعد
> الأكبر لقطاع العمود عن ٠.٤.
> ب. يجب ألا يقل بعد قطاع العمود في اتجاه طول الكمرة عن ٢٠ مثل قطر أكبر سيخ طولي ممتد
> من الكمرة عبر الوصلة.
> ج. إذا زادت قيمة الضغط المحوري في العمود عن ساء٠.٠٤A، يجب أن تحقق مقاومة العزوم
> القصوى لأعمدة الإطارات المتصلة بكمرات العلاقة التالية:
> Σ M_c ≥ 1.2 Σ M_g   Eq. [6-62]

**A finding, not a reading.** The strong-column/weak-beam check Σ M_c ≥ 1.2 Σ M_g
is printed under **6-8-2-4**, on p.6-87, not under 6-8-2-3-2. The module and the
case contract cite 6-8-2-3-2 for the joint-capacity convention; the equation
they describe is this one, one clause number along. That is for whoever owns the
contract to decide, and it is recorded here rather than edited.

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
