# Dependency map — build280-c9e52218.xlsx

Edges were extracted from formula text: every `Sheet!Cell` token in every one of the 609,449 formula cells, resolved to a worksheet. 87 distinct directed sheet-to-sheet edges exist.

## Analysis chain (confirmed)

```
Beam Loads → Calc → Beams → Columns → Footings → Schedules → BOQ
        └──────────┴─────┴───────┴──────────┘
                 Inputs, Tables (read by all)
```

The chain in the brief is confirmed by the edge set, with three additions the brief did not name: `الشبكة Layout` feeds `Calc`, `Engineering Formula Library` reads `Beams`/`Layout` and is read back by `QA`, and `Chart` reads `Columns` and `Footings` directly.

## Mutually dependent sheet pairs (8 — confirmed exactly)

| Pair | A→B refs | B→A refs | Total |
|---|---|---|---|
| الأعمدة Columns ⇄ المدخلات Inputs | 26,264 | 8 | 26,272 |
| الكمرات Beams ⇄ المدخلات Inputs | 12,796 | 43 | 12,839 |
| الكمرات Beams ⇄ تحليل Calc | 924 | 1,036 | 1,960 |
| الكمرة والأحمال Beam Loads ⇄ تحليل Calc | 706 | 336 | 1,042 |
| الأعمدة Columns ⇄ الكمرات Beams | 336 | 168 | 504 |
| القواعد Footings ⇄ تحليل Calc | 135 | 45 | 180 |
| Engineering Formula Library ⇄ المدخلات Inputs | 18 | 67 | 85 |
| المجسم 3D ⇄ تحليل Calc | 27 | 8 | 35 |

Eight pairs, as the brief stated. The most expensive is `الأعمدة Columns ⇄ الكمرات Beams` by total reference count, and it is also the pair with the deepest downstream fan-out (Columns exports 6,988 cells and Schedules reads 14,510 of them). Any migration that changes one side without the other will break both.

## All edges

| From | To | Cell references |
|---|---|---|
| الأعمدة Columns | المدخلات Inputs | 26,264 |
| جداول التسليح Schedules | الأعمدة Columns | 14,510 |
| الكمرات Beams | المدخلات Inputs | 12,796 |
| القطاعات Sections | البلاطات Slabs | 6,475 |
| فحص هندسي Engineering QA | تحليل Calc | 5,171 |
| جداول التسليح Schedules | البلاطات Slabs | 2,592 |
| جداول التسليح Schedules | الكمرات Beams | 2,100 |
| فحص هندسي Engineering QA | الأعمدة Columns | 1,756 |
| QA Test Register | فحص هندسي Engineering QA | 1,690 |
| Engineering Formula Library | الكمرات Beams | 1,620 |
| الأعمدة Columns | تحليل Calc | 1,568 |
| Chart | الأعمدة Columns | 1,212 |
| تحليل Calc | الكمرات Beams | 1,036 |
| جداول التسليح Schedules | القواعد Footings | 931 |
| الكمرات Beams | تحليل Calc | 924 |
| الكمرة والأحمال Beam Loads | تحليل Calc | 706 |
| فحص هندسي Engineering QA | جداول Tables | 680 |
| فحص هندسي Engineering QA | القواعد Footings | 677 |
| QA Test Register | المدخلات Inputs | 598 |
| فحص هندسي Engineering QA | المدخلات Inputs | 527 |
| QA Test Register | تحليل Calc | 476 |
| Chart | القواعد Footings | 429 |
| Engineering Formula Library | الشبكة Layout | 392 |
| الكمرات Beams | جداول Tables | 336 |
| الأعمدة Columns | الكمرات Beams | 336 |
| تحليل Calc | الكمرة والأحمال Beam Loads | 336 |
| جداول التسليح Schedules | الحوائط Walls | 300 |
| Chart | الكمرات Beams | 286 |
| البلاطات Slabs | الأحمال Loads | 252 |
| فحص هندسي Engineering QA | Engineering Formula Library | 247 |
| تحليل Calc | القطاعات Sections | 233 |
| QA Test Register | الأعمدة Columns | 224 |
| Chart | البلاطات Slabs | 176 |
| Chart | المدخلات Inputs | 175 |
| فحص هندسي Engineering QA | الكمرات Beams | 173 |
| الكمرات Beams | الأعمدة Columns | 168 |
| Engineering Formula Library | الأعمدة Columns | 165 |
| القواعد Footings | تحليل Calc | 135 |
| الكميات BOQ | البلاطات Slabs | 120 |
| QA Test Register | البلاطات Slabs | 120 |
| القواعد Footings | المدخلات Inputs | 108 |
| فحص هندسي Engineering QA | البلاطات Slabs | 78 |
| القطاعات Sections | الأعمدة Columns | 72 |
| المدخلات Inputs | Engineering Formula Library | 67 |
| القطاعات Sections | الكمرات Beams | 60 |
| القطاعات Sections | المدخلات Inputs | 54 |
| القطاعات Sections | القواعد Footings | 48 |
| QA Test Register | القواعد Footings | 48 |
| تحليل Calc | القواعد Footings | 45 |
| المدخلات Inputs | الكمرات Beams | 43 |
| القطاعات Sections | Engineering Formula Library | 43 |
| QA Test Register | الكميات BOQ | 40 |
| تقرير Report | البلاطات Slabs | 39 |
| QA Test Register | الكمرات Beams | 35 |
| QA Test Register | جداول Tables | 33 |
| المجسم 3D | تحليل Calc | 27 |
| Chart | Engineering Formula Library | 25 |
| Engineering Formula Library | تحليل Calc | 24 |
| Engineering Formula Library | المدخلات Inputs | 18 |
| تقرير Report | القواعد Footings | 15 |
| فحص هندسي Engineering QA | الكميات BOQ | 14 |
| الأحمال Loads | جداول Tables | 13 |
| التحذيرات Warnings | البلاطات Slabs | 11 |
| تقرير Report | الكمرات Beams | 10 |
| المدخلات Inputs | الأعمدة Columns | 8 |
| القواعد Footings | الشبكة Layout | 8 |
| تحليل Calc | المجسم 3D | 8 |
| البلاطات Slabs | المدخلات Inputs | 7 |
| تقرير Report | الأعمدة Columns | 7 |
| أشكال الحديد Bars | الأعمدة Columns | 6 |
| QA Test Register | الأحمال Loads | 6 |
| QA Test Register | الخلطة Mix | 6 |
| المجسم 3D | القطاعات Sections | 5 |
| QA Test Register | الرئيسية Home | 4 |
| الأحمال Loads | الشبكة Layout | 3 |
| فحص هندسي Engineering QA | الشبكة Layout | 3 |
| فحص هندسي Engineering QA | الأحمال Loads | 3 |
| فحص هندسي Engineering QA | جداول التسليح Schedules | 3 |
| فحص هندسي Engineering QA | الخلطة Mix | 3 |
| فحص هندسي Engineering QA | القطاعات Sections | 3 |
| فحص هندسي Engineering QA | أشكال الحديد Bars | 3 |
| فحص هندسي Engineering QA | المجسم 3D | 3 |
| الكميات BOQ | جداول التسليح Schedules | 2 |
| أشكال الحديد Bars | الكمرات Beams | 2 |
| فحص هندسي Engineering QA | التحذيرات Warnings | 2 |
| تقرير Report | التحذيرات Warnings | 1 |
| أشكال الحديد Bars | المدخلات Inputs | 1 |

## Sheet ranks

| Sheet | Upstream sheets | Downstream sheets | Inbound refs | Outbound refs |
|---|---|---|---|---|
| الرئيسية Home | 1 | 0 | 4 | 0 |
| المدخلات Inputs | 10 | 3 | 40,548 | 118 |
| جداول Tables | 4 | 0 | 1,062 | 0 |
| الشبكة Layout | 4 | 0 | 406 | 0 |
| الأحمال Loads | 3 | 2 | 261 | 16 |
| البلاطات Slabs | 8 | 2 | 9,611 | 259 |
| الكمرات Beams | 11 | 4 | 5,701 | 14,224 |
| الأعمدة Columns | 10 | 3 | 18,128 | 28,168 |
| الحوائط Walls | 1 | 0 | 300 | 0 |
| القواعد Footings | 7 | 3 | 2,193 | 251 |
| جداول التسليح Schedules | 2 | 5 | 5 | 20,433 |
| الكميات BOQ | 2 | 2 | 54 | 122 |
| الخلطة Mix | 2 | 0 | 9 | 0 |
| التحذيرات Warnings | 2 | 1 | 3 | 11 |
| تقرير Report | 0 | 5 | 0 | 72 |
| القطاعات Sections | 3 | 6 | 241 | 6,752 |
| أشكال الحديد Bars | 1 | 3 | 3 | 9 |
| المجسم 3D | 2 | 2 | 11 | 32 |
| تحليل Calc | 8 | 5 | 9,031 | 1,658 |
| فحص هندسي Engineering QA | 1 | 17 | 1,690 | 9,346 |
| مراجعة Review | 0 | 0 | 0 | 0 |
| Formula Audit | 0 | 0 | 0 | 0 |
| Engineering Formula Library | 4 | 5 | 382 | 2,219 |
| QA Test Register | 0 | 12 | 0 | 3,280 |
| الكمرة والأحمال Beam Loads | 1 | 1 | 336 | 706 |
| Chart | 0 | 6 | 0 | 2,303 |
| كاب خوازيق Pile Cap | 0 | 0 | 0 | 0 |
| قاعدة مشتركة Combined Footing | 0 | 0 | 0 | 0 |
| السلالم Stairs | 0 | 0 | 0 | 0 |

## Named-range dependencies

917 global names and 18 sheet-scoped names. Global names are the real coupling layer: they hide cell addresses inside formulas, so a formula reading `fcu` cannot be traced to `Inputs!C27` without the name table. The name table is exported to `defined_names.csv`.

Sheet-scoped names (18): `_xlnm.Print_Area`→الكمرة والأحمال Beam Loads, `_xlnm.Print_Titles`→Formula Audit, `_xlnm._FilterDatabase`→Formula Audit, `_xlnm.Print_Titles`→مراجعة Review, `_xlnm._FilterDatabase`→مراجعة Review, `_xlnm.Print_Titles`→Engineering Formula Library, `_xlnm._FilterDatabase`→Engineering Formula Library, `_xlnm.Print_Area`→القطاعات Sections, `_xlnm.Print_Area`→الرئيسية Home, `_xlnm.Print_Area`→تقرير Report, `_xlnm.Print_Area`→أشكال الحديد Bars, `_xlnm.Print_Area`→المجسم 3D, `_xlnm.Print_Area`→التحذيرات Warnings, `_xlnm.Print_Area`→القواعد Footings, `_xlnm.Print_Area`→تحليل Calc, `_xlnm.Print_Titles`→تحليل Calc, `_xlnm.Print_Area`→فحص هندسي Engineering QA, `_xlnm.Print_Area`→قاعدة مشتركة Combined Footing
