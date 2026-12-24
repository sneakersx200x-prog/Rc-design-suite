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
