# Long-term deflection: what the 2025 print says about the sustained part of the live load

Read on 26 Dec from `ECP203-2025-compressed-6f2d5588.pdf`. Chapter 4's offset is
**PDF = printed + 80**, checked again on this range: p.4-60 = PDF 140 through
p.4-75 = PDF 155, each page's footer read (٦٠-٤ … ٧٥-٤). The deflection clauses
are pp.4-60 to 4-65; p.4-66 and on is cracking.

## The answer, in one line

**The print gives no numeric share for the sustained part of the live load.** It
names the quantity — «الجزء الدائم من الأحمال الحية» — and leaves its value to
the designer. So any fraction in this app is a project decision, not a code
value, and must be recorded with its source.

## The clauses, as printed

### p.4-62 — ٢-١-١-٣-٤ «زيادة مقدار الترخيم مع الزمن» (Long-term Deflection)

> يسبب الزحف والانكماش للمنشآت الخرسانية المعرضة لعزوم الانحناء ترخيماً إضافياً
> يزداد مع الزمن، وتتأثر قيمته بالقصورى وبكمية تسليح الضغط في القطاع. ويمكن حساب
> الترخيم الإضافي المتولد بضرب قيمة الترخيم اللحظي الناتجة عن الأحمال الدائمة في
> المعامل α الذي يؤخذ من العلاقة التالية:

**Eq [4-73]: α = ξ / (1 + 50 μ′)**

ξ from **شكل (٣١-٤)** «علاقة زمن تحميل المنشأ بمعامل الترخيم للأحمال الدائمة»:

| after | ξ |
| --- | --- |
| 3 months | 1.00 |
| 6 months | 1.20 |
| 12 months | 1.40 |
| five years or more | 2.00 |

μ′ is the compression steel ratio at midspan of beams and slabs (simply
supported and continuous) and at the support of cantilevers, per ٢-١-٢-٤ (د-هـ).

The page also warns that a steel stress above 420 N/mm² may require extra checks
on deflection, especially where the working stress exceeds 200 N/mm².

### p.4-63 — ٢-١-١-٣-٤ «الترخيم الكلي» and ٢-١-٢-٣-٤ the limits

Total deflection = immediate (٢-١-١-٣-٤) + long-term (Eq [4-73]).

| item | limit | equation |
| --- | --- | --- |
| total, beams and slabs, one-way and two-way | L/250 | [4-74] |
| total, cantilevers | L/450 | [4-75] |
| immediate, live load only | L/360 | [4-76] |
| that immediate part | Δ_i = Δ_(D+L) − Δ_D | [4-77] |

### p.4-64 — the equation the sustained share enters

> يتم حساب الترخيم الكلي الإضافي على أساس الترخيم الحادث مع الزمن نتيجة مجموع
> الأحمال الدائمة شاملة الأحمال الميتة **والجزء الدائم من الأحمال الحية** بعد إضافة
> العناصر غير الإنشائية، بالإضافة إلى الترخيم اللحظي الحادث من الأحمال الحية
> مطروحاً منها الترخيم اللحظي المحسوب للجزء الدائم من الأحمال الحية، وطبقاً
> للمعادلة التالية:

**Δ_incr = [Δ_D + Δ_Ls] (α₁ − α₂) + (Δ_L − Δ_Ls)** — Eq [4-80]

where Δ_Ls is «الترخيم اللحظي المحسوب للجزء الدائم من الأحمال الحية», α₁ the
long-term factor at the later time, α₂ the factor at the time the non-structural
elements go in. The two limits for that increment are **L/480** [4-78] and
**L/240** [4-79].

### p.4-64 to 4-65 — when deflection may go uncalculated

٢-١-٣-٣-٤: no deflection calculation is needed for one-way beams and slabs in
ordinary buildings under uniform, light loads where the live load does not
exceed **5 kN/m²**, spans are under **6 m**, cantilevers are at most **2 m**, and
the span/depth ratio falls inside **جدول (١٠-٤)**:

| element | simply supported | continuous one side | continuous both sides | cantilever |
| --- | --- | --- | --- | --- |
| solid slabs | 25 | 28 | 31 | 10 |
| ribbed slabs and buried beams | 20 | 23 | 24 | 8 |
| stiff beams | 12 | 14 | 16 | 5 |

## What this means for `beam_deflection.dart`

`sustainedLiveFraction` is a required input with no default, which is the right
shape: the print gives no value to default to. Whatever number a project carries
must be recorded with where it came from, and it must not be confused with the
live share of the *factored* load, which is a different quantity.

The print does give the two factors that sit around it: ξ at four ages and
α = ξ/(1 + 50 μ′), both read above.
