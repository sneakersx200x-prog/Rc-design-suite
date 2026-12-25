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

## Status

The site-layout screen (`layout_screen.dart`, `layout_engine.dart`) is written
against this glossary. The other modules follow as their reasons are
translated; until a module is done, its reasons still print English and this
file does not claim otherwise.

## Checks on the Arabic, and what they cannot see

`test/l10n_keys_test.dart` asserts every `tr('...')` literal has an Arabic
entry. `test/l10n_schedule_notes_test.dart` walks the schedule page's own
elements. `test/l10n_slot_arity_test.dart` reads every `trf` call site and
asserts the literal's `{n}` slots match the arguments passed.

The arity check catches **a value with nowhere to go** - a number the code
computed that the sentence never prints. `column_screen.dart:1513` passed the
tie count to a three-slot sentence for as long as that sentence existed.

It cannot catch **a value in the wrong place**. "three flights of {0} with {1}
half landings" had two slots and two arguments; the arity was right and the
meaning was wrong, because `stair_space.dart:791` passes a half-landing length
in metres into a slot the English described as a count. The Arabic translated
the English faithfully and inherited the bug. Nothing that reads only the
dictionary or only the arity can see that.

Recorded wrong-noun instances, with their call sites:

| sentence | slot holds | call site |
| --- | --- | --- |
| `three flights of {0} with a {1} landing` | half-landing length, m | `stair_space.dart:791` |

### Proposal: typed slots

A slot carries its kind in the literal - `{1:length_m}`, `{0:count}` - and the
call site must pass a value of that kind. That is what would have caught the
stair row on the day it was written, and it is the only shape found so far that
no check reads.

Cost: 362 distinct literals in `lib/l10n.dart` would have to be annotated, and
every `trf` call site checked against them. Not a change to make at the end of a
day; it belongs in its own pass with the same green-tests-per-commit discipline
as the proofread.

### How deep the wrong-noun class is, and why

One instance (the stair landing), found by reading a call site. A heuristic over
all 391 `trf` call sites looked for a count in a dimension slot or a dimension in
a count slot and returned nine candidates; all nine are false positives, because
`mm(...)` wrapping a value is a length by construction and Dart's `.length` on a
string or a list is not a count any sentence prints.

The class cannot spread here for a structural reason worth keeping: the
sentences are built from templates whose slots are filled with `sym(mm(...))` or
with a count at the point of writing, so the noun and the value are decided in
the same place. The stair row broke that rule by passing `_m(midLandingMm)` into
a slot the English described as a count.

### Unfinished

The shapes above are covered across the corpus. The middle of it - the 741 long
sentences - has **not** been read end to end; it has been worked by shape
(verdict word, cause and consequence, idiom, noun, unit), which is not the same
thing. That read is a separate pass over several sessions, in module order, and
the order should follow what the engineer opens first (beam and slab before
geotech), not the file tree.
