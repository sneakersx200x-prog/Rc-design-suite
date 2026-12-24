# The seismic wall's minimum reinforcement, and what it is not

**Who this is for:** whoever owns `apps/mobile_app/lib/walls_engine.dart`. The
file is not mine to edit; this is the request, with the clause read and the
numbers as the page prints them.

**The finding in one line:** a shear wall designed through 6-5-2-1 and checked
against 6-5 alone has never been compared with the seismic minimums of 6-8-3-3.
`walls_engine.dart` does not cite 6-8-3-3 anywhere — the audit of its 134 `6-x`
strings found `6-8-3-1`, `6-8-3-2`, `6-8-3-4` and `6-8-3-5`, and not this one.

## The clause, as printed

ECP 203-2025, **6-8-3-3 «تسليح حوائط القص»**, printed page **6-91**, PDF page
**284**, offset **+193** on this print (sha256
`322001330e316b4caf0adf09b9f7bf982b8e13e37f5956961f548957b4a8ec84`). Read from
300 dpi crops of the page; the page's own top still carries the tail of 6-8-2
and figure (6-42), so a heading crop of its top reads as a frames page.

> يجب وضع صلب التسليح في الحائط على هيئة شبكتين على وجهي الحائط وتحدد التسليح
> الرأسي والأفقي الموزع طبقاً للبندين (٦-٨-٣-٣-١)، (٦-٨-٣-٣-٢) ويتم تركيز صلب
> تسليح رأسي طبقاً للبند (٦-٨-٣-٣-٣).

### 6-8-3-3-1 التسليح الرأسي الموزع

> أ. أدنى نسبة للتسليح الرأسي الكلى الموزع بالوجهين تساوى ٠٫٢٥٪.
> ب. لا يقل قطر أسياخ التسليح المستخدمة عن ١٠ مم ولا تزيد المسافة بين الأسياخ
> الرأسية على ٢٠٠ مم.

### 6-8-3-3-2 التسليح الأفقي الموزع

> أ. أدنى نسبة للتسليح الأفقي الكلى الموزع تساوى ٠٫٢٥٪.
> ب. لا يقل قطر أسياخ التسليح المستخدمة عن ١٠ مم ولا تزيد المسافة بين الأسياخ
> الأفقية على ٢٠٠ مم.
> ج. إذا كانت مساحة صلب التسليح الرأسي الموزع أكبر من ١٪ من مساحة القطاع، يضاف
> للتسليح الأفقي كانتات حباية مغلقة لا يقل قطرها عن ٨ مم أو ٠٫٢٥ من قطر أسياخ
> التسليح الرأسي أيهما أكبر لربط التسليح الرأسي والأفقي معاً على جانبي الحائط
> مخترقاً سمك الحائط بواقع أربع نقاط على الأقل في المتر المسطح.

### 6-8-3-3-3 التسليح الرأسي المركز

> أ. يتم تركيز صلب تسليح رأسي في كل نهاية من نهايات الحائط وكذلك في الأركان
> وأماكن تقاطعات الحوائط مع بعضها البعض كما هو موضح بشكل (٦-٤٣).

Its item د, which runs onto printed 6-92, adds: «يتم ربط أسياخ التسليح الرأسي
المركز بكانات تفي بالاشتراطات الواردة في البند (٦-٨-٢-٣-٢)».

## The numbers, as a list to implement

| what | value | where |
| --- | --- | --- |
| vertical distributed steel, total over both faces | **≥ 0.25 %** of the section | 6-8-3-3-1 (أ) |
| vertical bar diameter | **≥ 10 mm** | 6-8-3-3-1 (ب) |
| vertical spacing | **≤ 200 mm** | 6-8-3-3-1 (ب) |
| horizontal distributed steel, total | **≥ 0.25 %** | 6-8-3-3-2 (أ) |
| horizontal bar diameter | **≥ 10 mm** | 6-8-3-3-2 (ب) |
| horizontal spacing | **≤ 200 mm** | 6-8-3-3-2 (ب) |
| ties, when the vertical distributed steel **> 1 %** of the section | closed hoop **≥ 8 mm** or **0.25 × the vertical bar diameter**, whichever is larger, crossing the wall's thickness at **≥ 4 points per square metre** | 6-8-3-3-2 (ج) |
| concentrated vertical steel | at every wall end, at corners, and where walls intersect, per figure (6-43) | 6-8-3-3-3 (أ) |
| the concentrated bars' ties | per **6-8-2-3-2** | 6-8-3-3-3 (د) |

**State: not implemented.** `walls_engine.dart` carries no citation of 6-8-3-3
and no minimum of its own for the seismic wall's distributed steel.

## What this clause is not

**It is not a replacement for 6-5.** 6-8-3-1 (ب), printed 6-90, says the
provisions of 6-5 may be used only within the limits of 6-8 — «… استخدام
التوصيات الواردة في البند (٦-٥) إلا في الحدود المذكورة في هذا البند». So the
wall is designed by 6-5 **and** it carries the seismic minimums of 6-8-3-3, and
**where the two give different amounts of steel, the larger governs.** Dropping
6-5 because 6-8-3-3 exists would be the same error in the other direction, and a
0.25 % minimum is far below what 6-5 usually requires.

**It is not the whole seismic wall.** Two neighbouring clauses on printed 6-92
(6-8-3-4 and 6-8-3-5) govern the wall's bending and shear: the bending is
designed by **4-2-1**'s maximum-strength method and must count both the
distributed and the concentrated vertical steel, and the shear is Eq [6-65],
`q_umax = 0.9 α_c √(f_cu/γ_c) + μ_st f_y/γ_s ≤ 0.55 √(f_cu/γ_c)`. The engine
already carries the shear equation and does not carry the bending route of
6-8-3-4 (أ) — it designs the wall as a column section by 6-4-4 to 6-4-6.

## Where the reading lives

`docs/references/ecp203-readings.md`, the ninth and tenth batches: 6-8-3-3 on
printed 6-91 and 6-8-3-4 with 6-8-3-5 on printed 6-92, each with the five fields
and the verbatim text.
