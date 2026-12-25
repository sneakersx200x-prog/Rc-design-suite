# Arabic glossary for the app's engineering text

One term per concept, in one place, used by every screen. A screen that needs a
word takes it from here; it does not invent a second Arabic for the same thing,
because a reader who learns «باكية» on one screen must not meet «خليّة» for the
same bay on the next.

The words themselves live in `apps/mobile_app/lib/l10n.dart` (the dictionary
`_ar`, keyed by the English sentence). This file is the reference those entries
are written against: it is where a term is decided, and it is what a new screen
is checked against.

## What stays Latin

His rule, and it holds on every screen:

- A clause, an item, a table, an equation, a page, a figure and a code name stay
  exactly as the code prints them: `cl. 4-3-1-3-2`, `p. 4-66`, `Eq 4-82`,
  `[4-81]`, `Table 4-10`, `ECP 203-2025`.
- A symbol and a unit stay as they are: `f_cu`, `fy`, `L/S`, `beta_p`, `L/t`,
  `a/35`, `kN/m2`, `mm`, `m²`.
- A path and an identifier stay as they are: `lib/slab_two_way.dart`,
  `minColumnSpacingM`, `layout.combinedPairs`.
- The words around them are Arabic. A reference is never renumbered into
  Arabic-Indic digits, and an English word is never left standing inside an
  Arabic sentence.

## Digits

Numbers in this app are Latin, everywhere: `203`, `6-8-1-3`, `2.5`, `420`.
A clause number, a page, a table number and a quantity are read against a
printed document, and Arabic-Indic digits would make the reader translate before
he can match the page in his hand. That is the one thing a reference exists for.
So a clause is «بند 6-8-1-3», a code is «الكود المصري 203/2025», and a cover is
«40 مم» - the digits Latin, the words around them Arabic.

## Geometry and the model

| English | Arabic | Note |
| --- | --- | --- |
| plot, site | قطعة الأرض | not «الموقع» alone when it means the plot |
| bay | باكية | the space between two grid lines |
| span | بحر | the distance a member spans; a bay is not a span |
| short span | البحر القصير | |
| effective span | البحر الفعلي | |
| grid | الشبكة | |
| grid line | خط الشبكة | |
| support | ركيزة | |
| boundary, edge | الحد | |
| corner | ركن | |
| opening | الفتحة | |
| slope | الميل | |
| ground fall | فرق منسوب الأرض | |
| floor | الدور | |
| floors (count) | الأدوار | |
| storey height | ارتفاع الدور | |

## Members and elements

| English | Arabic | Note |
| --- | --- | --- |
| column | عمود | |
| corner column | عمود ركني | |
| edge column, boundary column | عمود طرفي | |
| interior column | عمود داخلي | |
| beam | كمرة | |
| edge beam | كمرة الحافة | |
| slab | بلاطة | |
| solid slab | بلاطة مصمتة | |
| panel | بلاطة | one panel is one بلاطة, never «لوح» |
| footing | قاعدة | |
| combined footing | قاعدة مشتركة | |
| footing projection | بروز القاعدة | |
| pile cap | قاعدة خازوقية | |
| thickness | السمك | «سُمك البلاطة», «سمك الكمرة» |
| clear cover | الغطاء الصافي | |

## Design and checks

| English | Arabic | Note |
| --- | --- | --- |
| two-way | باتجاهين | |
| one-way | باتجاه واحد | |
| continuity | الاستمرارية | |
| deflection | الترخيم | |
| bending | الانحناء | |
| shear | القص | |
| punching | الاختراق | |
| torsion | اللي | as the code prints it |
| settlement | الهبوط | |
| reinforcement, steel | التسليح, الحديد | «التسليح» for the subject, «الحديد» for the bars |
| stirrup | الكانة | |
| spacing | المسافات, التباعد | «المسافات» between columns, «التباعد» between bars |
| merge (two columns into one) | الدمج | |
| clear space | الصافي | «صافي بين قاعدتين» |
| utilisation | الاستغلال | |
| capacity | السعة | |

## Loads and materials

| English | Arabic | Note |
| --- | --- | --- |
| dead load | الحمل الميت | |
| live load | الحمل الحي | |
| design load | حمل التصميم | |
| factored | مضروب في معاملات | |
| steel grade | رتبة الحديد | |
| concrete grade | رتبة الخرسانة | |
| aggregate | الركام | |
| durability | الديمومة | |
| fire period | مدة مقاومة الحريق | |

## The words a reason line uses

| English | Arabic | Note |
| --- | --- | --- |
| clause | بند | `cl.` in a reference stays `cl.` |
| item | فقرة | `item 3` is «فقرة 3» |
| table | جدول | |
| equation | معادلة | |
| page | ص. | `p. 4-66` is «ص. 4-66» |
| code | الكود | «الكود المصري 203-2025» |
| computed | محسوب | |
| your input | مدخلك | |
| engineering origin | أصل هندسي | a choice the engine makes, not a code rule |
| review | مراجعة | the verdict chip |
| not applicable | لا ينطبق | |
| governing panel | البلاطة الحاكمة | |
| trial, orientation tried | اتجاه اتجرب | |

## The stair sheet

One term per idea, and the same term on every screen that prints it. The
stair's geometry has its own vocabulary and it is fixed here so the stairs
sheet, the stair report and the drawings cannot drift apart.

| English | Arabic | note |
| --- | --- | --- |
| riser | القائمة | one step's height |
| risers | القوائم | the count, plural |
| going | النائمة | one step's depth |
| goings | النائمات | the count, plural |
| 2R + T | 2R + T | the comfort rule's own symbols, Latin |
| slope | الميل | the flight's angle |
| half landing | البسطة الوسطى | **open**: the user has not settled this word; Egyptian practice says «بسطة» and the qualifier is mine |
| clear height over the flight | الارتفاع الصافي فوق القلبة | **open**: «الخلوص» is the other candidate; both are used in practice |
| stair width | عرض السلم | |
| clear span | البحر الصافي | |
| effective span | البحر الفعّال | |
| waist | الشاحط | the inclined slab the steps sit on |
| waist thickness | سماكة الشاحط | |
| landing beam | كمرة البسطة | |
| crank | الكسحة | the bent-up point of a bar |
| bend diameter | قطر العطفة | |
| anchorage length | طول التثبيت | the symbol Ld stays Latin |
| short of the floor | أقل من الأرضية | the stair's rise against the storey |
| over the storey | أعلى من الدور | |
| OK / FAIL | سليم / فاشل | the state words the sheets already used |
| member check state | سليم / مراجعة / راسب | **one word, in the state column.** A member's verdict is one word and it lives in the state column; the value column carries the comparison or the number. «ناجح» is a test result and a pass/fail count, never a member state. |
| OVER / UNDER | أعلى من الحد / أقل من الحد | a limit the value crosses |
| IN BAND / OUT | داخل المدى / خارج المدى | the comfort band |
| LOW | منخفض | |
| CHECK | تحقق | |
| REVIEW | مراجعة | the verdict chip, unchanged from the site layout |

The rules table's own labels are translated as labels, not as sentences:
«القائمة، الأقصى», «القوائم في القلبة الواحدة», «البسطة، بالنائمات».


## Status

The site-layout screen (`layout_screen.dart`, `layout_engine.dart`) and the
stairs sheet (`stairs_screen.dart`, `stair_space.dart`) are written against this
glossary. The other modules follow as their reasons are translated; until a
module is done, its reasons still print English and this file does not claim
otherwise.
