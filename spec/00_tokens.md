# التوكنز — مرجع واحد لكل الشاشات

مفيش رقم لون في أي مواصفة. الاسم هو العقد.

| الدور | التوكن |
|---|---|
| أرضية الشاشة | `SheetPalette.dark.ground` |
| سطح الكارت | `SheetPalette.dark.card` |
| الخط الفاصل | `SheetPalette.dark.hairline` |
| نص أساسي | `SheetPalette.dark.ink` |
| نص ثانوي / لافتة | `SheetPalette.dark.muted` |
| نص خافت (رمز، وحدة) | `SheetPalette.dark.mutedDeep` |
| الشيء المختار والزر الأساسي | `SheetPalette.dark.brand` |
| نجاح · مراجعة · فشل | `SheetPalette.dark.pass` · `.review` · `.fail` |
| سيخ التسليح | `MColors.rebar` |
| الكانة وخطوط مساعدة | `MColors.stirrup` |
| حد الخرسانة | `MColors.concreteEdge` |
| وش الغطاء | `MColors.coverFace` |
| خطوط الأبعاد | `MColors.dimension` |

**حالة `open`** (محسوب ومرجعيته لسه متقرأتش): رمادي-مزرقة. لازم تتضاف كتوكن في `SheetPalette` باسم `open` — مش رقم في الشاشة.
**حالة `inputBlocked`**: `SheetPalette.dark.mutedDeep`.

**الخطوط:** Manrope (400/500/600/700/800) للنصوص، IBM Plex Mono (400/500/600) للأرقام والرموز والوحدات.
**الأرقام والرموز دائمًا LTR معزولة** (`Directionality.ltr` أو `\u2066…\u2069`) — من غيرها `b = —` بتتقري `— = b`.
