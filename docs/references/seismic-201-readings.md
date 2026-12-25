# The 201 chapter 8 readings, one row per clause

Every number the seismic module cites, with the printed page it was read on, the
PDF page in our scan and the offset measured for that page.

No page images are kept here. The print is a copyrighted book, this repository is
public, and a picture of its pages is a copy of the book. The evidence for a
reading is the clause, the page, the offset, the text as printed and the sha of
the print it was read from - the quotation is the proof, and it is the form a
reader can check against his own copy.

**Print.** `docs/references/ecp-201-2012.pdf`, 230 pages, page images with no
text layer, sha256 `865118a1b4e279848daee6a6c953b5032e8e087e853db06a2c9d78ffa14ec284`.
The header on the chapter 8 pages reads «الكود المصرى لحساب الأحمال والقوى في
الأعمال الإنشائية وأعمال المباني ٢٠١١» and «الباب الثامن».

**The offset is measured per page, not assumed.** In chapter 8 every footer read
so far gives PDF = printed + 25 (141=116, 147=122, 150=125, 162=137, 163=138,
175=150, 181=156). In chapter 7 it is + 24 (105=81). The constant changes between
the chapters, so each row carries its own page and its own offset, and a row
without a footer read is marked as not read rather than computed.

| clause | printed page | PDF page | offset | read |
| --- | --- | --- | --- | --- |
| 8-1-2 | 108 | 133 | +25 | verification pass |
| 8-4-1 | 116 | 141 | +25 | verification pass |
| 8-4-1-1 | 116 | 141 | +25 | verification pass |
| 8-4-1-4 | 120 | 145 | +25 | verification pass |
| 8-4-2-1-3 | 120 | 145 | +25 | verification pass |
| 8-4-2-1-4 | 120 | 145 | +25 | verification pass |
| 8-4-2-2 | 123 | 148 | +25 | verification pass |
| 8-4-2-5 | 126 | 151 | +25 | verification pass |
| 8-4-2-6 | 126 | 151 | +25 | verification pass |
| 8-4-2-7 | 126 | 151 | +25 | verification pass |
| 8-4-3 | 126 | 151 | +25 | 25 December: time-history representation, 8-4-3-1 General and 8-4-3-2 artificial records |
| 8-6-3-2 | 129 | 154 | +25 | verification pass |
| 8-6-3-3 | 130 | 155 | +25 | verification pass |
| 8-7-1 | 134 | 159 | +25 | verification pass |
| 8-7-3 | 136 and 137 | 161 and 162 | +25 | 25 December: the method starts on 136 (8-7-3-2 General, Eq 8-16), lambda is on 137 |
| 8-7-3-2-1 | 136 | 161 | +25 | verification pass |
| 8-7-3-2-2 | 137 | 162 | +25 | 24 December, from the image |
| 8-7-3-2-3 | 137 and 138 | 162 and 163 | +25 | 24 December, from the image |
| 8-7-3-2-4 | 138 and 139 | 163 and 164 | +25 | 25 December: starts on 138 (Eq 8-19), item 4 (1.2 for 0.6) on 139 |
| 8-7-3-3 | 139 | 164 | +25 | verification pass |
| 8-7-3-5-1 | 143 | 168 | +25 | verification pass |
| 8-7-3-5-2 | 145 | 170 | +25 | 24 December, from the image |
| 8-7-4 | 146 | 171 | +25 | verification pass |
| 8-8-2-2 | 150 | 175 | +25 | verification pass |
| 8-8-2-4 | 151 | 176 | +25 | verification pass |
| 8-8-2-6 | 152 | 177 | +25 | verification pass |
| 8-8-3-2 | 154 | 179 | +25 | verification pass |

## The clause the element-action gap cites, as it is printed

Clause 8-7-3-2-3, printed page 137 (PDF 162), heading as printed:

> ٨-٧-٣-٢-٣ توزيع القوى الأفقية الناتجة عن الزلازل
> Distribution of the Horizontal Earthquake Forces

and its item 5, printed page 138 (PDF 163), as printed:

> توزع القوى الأفقیة F_i والمحددة من المعادلة (٨-١٨) أو (٨-١٧) على عناصر مقاومة
> الأحمال الأفقیة حسب جساءتها الفعلیة باعتبار أن بلاطات الأدوار متنا هية الجساءة.

«متنا هية» is printed with a space inside the word in the original. It is
transcribed as printed; the space is a typographical error of the book, not of
this record.

The same page carries the next heading, 8-7-3-4 «تأثير عزوم اللي الإضافية /
Accidental Torsional Effects», with M_ti = e_ai F_i as eq (8-19).

## The wind clause

7-1-4, printed page 81 (PDF 105), offset +24, image
. The page is the start of chapter 7,
«أحمال الرياح على المباني والمنشآت», and its item 4 reads as printed:

> عند حساب أحمال الرياح على المنشآت والمباني العادية يتم حساب أحمال الرياح طبقاً
> للإسلوب الوارد بالبند (٧-٣) أما بالنسبة للمباني والمنشآت ذات الطابع الخاص مثل:
> ١- المباني والمنشآت ذات الأشكال غير المألوفة. ٢- المباني والمنشآت ذات القابلية
> للإهتزاز غير العادي تحت تأثير الرياح مثل الأسقف المعلقة والأسقف غير الجاسئة
> وغيرها.

## What this file does not claim

A row marked "verification pass" was read during the seismic verification of 24
December and the page is the one the engine cites beside the number. Those
readings are not re-transcribed here: this file records where each number was
read, and the two re-read on 24 December carry their images. A row with no image
is a reading without a photograph, which is weaker than a photograph and is
recorded as what it is.

## 8-7-3-5-2, printed 145 (PDF 170), offset +25: the vertical component, read in full

Read on the scan the user sent on 24 December, sha256
`865118a1b4e279848daee6a6c953b5032e8e087e853db06a2c9d78ffa14ec284` - the same
print this file was written from, so the page and the offset above are the ones
already in the table. The footer of PDF 170 reads ١٤٥, PDF 169 reads ١٤٤ and PDF
171 reads ١٤٦, so +25 is measured on this page and not carried over.

The heading is «٨-٧-٣-٥-٢ المركبة الرأسية لأحمال الزلازل / Vertical Component of
the Earthquake Action», and the clause is five items. Item 1, as printed:

> ١- يجب أن تؤخذ المركبة الرأسية لأحمال الزلازل المعرفة في البند (٨-٤-٣-٢) في
> حساب القوى على المنشآت في الحالات الآتية:
> - جميع المنشآت في حالة ما إذا كانت المركبة الرأسية للعجلة الأرضية التصميمية
>   (a_vg) أكبر من 0.25g.
> - العناصر الأفقية وشبه الأفقية ذات بحور (٢٠.٠) متر أو أكثر.
> - الكوابيل الأفقية وشبه الأفقية ذات البحور التي تزيد على ٥٠.٠ أمتار.
> - الكمرات سابقة الإجهاد الأفقية وشبه الأفقية.
> - الكمرات الحاملة للأعمدة (وذلك بالنسبة للمباني القائمة). أما المباني المستجدة،
>   فيجب عمل الدراسات الخاصة في حالة السماح بعمل هذا النظام الإنشائي بها.
> - المنشآت المعزولة زلزالياً (Base isolated structures).

Item 2, the three combinations:

> ٢- يتم تجميع تأثير المركبات الثلاث لأحمال الزلازل (باستثناء المنشآت المنفذة
> بنظام الحوائط الحاملة من الطوب) كما يلي:
> أ- E(Fx) + 0.30 E(Fy) + 0.30 E(Fz)
> ب- 0.30 E(Fx) + E(Fy) + 0.30 E(Fz)
> ج- 0.30 E(Fx) + 0.30 E(Fy) + E(Fz)
> مع مراعاة أنه يجب أن تؤخذ إشارة كل مركبة في الاتجاه الأكبر تأثيراً على المنشأ.

Items 3 and 4 say where the vertical effect is carried: the analysis may be a
partial model of the structure holding only the elements under study, with the
stiffness of their neighbours accounted for; and the vertical component is
taken into account only for those elements and the members that support them
directly.

Item 5, as printed:

> ٥- في حالة عمل تحليل غير إستاتيكي خطى للمنشأ non-linear static analysis فإنه
> يمكن إهمال المركبة الرأسية للأحمال الناتجة عن الزلازل.

### Three things a build can get wrong here

**The gate is `a_vg > 0.25g`, not a fraction of the horizontal `a_g`.** The
functions this module used to carry read table (8-5) as 0.45 or 0.90 of the
horizontal acceleration. That is the size of the vertical acceleration; this
item is the different question of whether it is large enough to be applied at
all. A build that multiplies by 0.45 and stops has answered the second question
with the first one's number.

**The six cases are the only places the component applies.** Five of them are
properties of the element - span of 20.0 m or more, a cantilever over 50.0 m,
prestressed beams, beams carrying columns, base-isolated structures - and one
is the acceleration gate. An element that is in none of them does not get a
vertical component, whatever the spectrum says.

**Two printed numbers are recorded as printed, not corrected.** «بحور (٢٠.٠)
متر» and «التي تزيد على ٥٠.٠ أمتار» are what the page shows. A 50 m cantilever
is a strange threshold for a load code, and if it is a typographical error of
5.0 m the page does not say so; a build that needs the cantilever case has to
ask rather than assume either reading. Item 5's Arabic («غير إستاتيكي خطى»,
non-static linear) and its English gloss (`non-linear static analysis`) do not
say the same thing either; both are on the page, and the discrepancy is the
book's.

**Ruling on that line, 24 December: the English decides.** The Arabic has the
two words in the wrong order - «إستاتيكي غير خطى» is what the sentence means, and
the printed English on the same line says it. So item 5 is read as: a non-linear
static analysis may neglect the vertical component. The inversion is recorded
here so that nobody after this reads the Arabic as printed and builds the
opposite rule.

**The two decimal numbers are recorded as printed and are not corrected.**
«(٢٠.٠) متر» and «٥٠.٠ أمتار» are what the page shows, parenthesised decimal and
all, and both are odd for a load code - a 50 m cantilever most of all. The build
carries them as printed and shows them in the row; a reviewer decides whether
the print is wrong. The engine's cantilever case carries `reviewNumber: true`
for exactly this reason: the row says «الرقم المطبوع ٥٠.٠ م — راجعه» instead of
choosing a smaller number.

### What the module has for it

Nothing. The vertical functions were removed from `seismic_engine.dart` on 24
December because nothing called them, and the page says «مش منفّذ» under the
vertical row. This reading is the caller's specification: a gate over the six
cases, and the spectrum only behind it.

## Table (8-5) and Eqs (8-6) to (8-9), printed 124 (PDF 149), offset +25: the vertical spectrum

Read on the same scan, sha256 `865118a1...`. PDF 149's footer reads ١٢٤, and the
two pages either side read ١٢٣ and ١٢٥, so +25 is measured here too.

The table, as printed:

| Spectrum | a_vg / a_g | T_B | T_C | T_D |
| --- | --- | --- | --- | --- |
| Type (1) | 0.45 | 0.05 | 0.15 | 1.0 |
| Type (2) | 0.90 | 0.05 | 0.15 | 1.0 |

and item 2 under it: «المركبة الرأسية للعجلة الأرضية التصميمية (a_vg) من طيف
التجاوب لا تعتمد على نوع التربة» - the ratio does not depend on the soil.

The four equations of the vertical elastic spectrum, as printed:

> 0 ≤ T ≤ T_B : S_ve(T) = a_vg γ_I [1 + (T/T_B)(3.0 η_v − 1)]      (8-6)
> T_B ≤ T ≤ T_C : S_ve(T) = 3.0 a_vg γ_I η_v                       (8-7)
> T_C ≤ T ≤ T_D : S_ve(T) = 3.0 a_vg γ_I η_v [T_C / T]             (8-8)
> T_D ≤ T ≤ 4 sec : S_ve(T) = 3.0 a_vg γ_I η_v [T_C T_D / T²]      (8-9)

where η_v is the vertical column of table (8-4) p.123 - 1.00 welded, 0.75
bolted or riveted, 0.70 reinforced concrete, 0.75 prestressed, 0.65 masonry
walls - and γ_I is the importance factor of table (8-9) p.149.

### Is it the horizontal shape with a factor? No.

The horizontal elastic curve of 8-4-2-4 is a plateau of **2.5** on `S a_g γ_I`
with the damping correction η, and its design version divides by R. The
vertical is a plateau of **3.0** on `a_vg γ_I η_v`, it carries **η_v** (a
different column of table 8-4, not η), it takes **a_vg = 0.45 a_g or 0.90 a_g**
from its own table, its corner periods are **0.05 / 0.15 / 1.0** against the
horizontal's 0.05-0.20 / 0.25-0.80 / 1.2-2.0, and **there is no R**: this is the
elastic spectrum the vertical component is taken from, and 8-7-3-5-2 applies it
as E(Fz) in the three combinations, not as a design spectrum to be reduced.

So the vertical is a different curve with different numbers, not the horizontal
multiplied. A build that scaled the horizontal by 0.45 would get the plateau
right by accident at T = 0 and wrong everywhere else.

### What is now in the engine

`SeismicActions.verticalAgRatio(type)` and
`SeismicActions.verticalElastic(t: , avg: , gammaI: , etaV:)`, the four
equations above, returning null past 4 s because the page prints nothing there.
Eight tests hold it to numbers worked out longhand from the equations.
