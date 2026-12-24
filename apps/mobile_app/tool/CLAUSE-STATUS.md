# حالة كل بند بيستشهد بيه التطبيق

مولّد بـ`guide/tools/audit_citations.py --report`. متعدّلش بإيدك.

> **قاعدة:** الترتيب المطبوع مش حجة. الرقم يتحقق من الفهرس الرسمي. العكس أداة بتوصل للفهرس، مش قانون. ولو الرقم مش في الفهرس، يبقى غير محدد — مش صح ولا غلط.
>
> **قاعدة:** لا ربط صفحة ببند قبل قراءة فوتر الصفحة، ولا استشهاد من غير فوتر.
>
> **قاعدة:** الرقم من غير صفحة مش عنوان.
>
> **قاعدة:** البند اللي حالته `recheck` أو `content-only` أو `OPEN` ما يتبنيش عليه تصحيح في التطبيق.
>
> **قاعدة:** البند اللي مش مطبوع في الطبعة المعتمدة ما ينفعش يبقى استشهاد — ينفع يبقى ملاحظة تقول إنه مش مطبوع.
>
> **قاعدة:** رقم بيطلع أربع مجموعات — فكّر خمسة. وبيطلع خمسة — فكّر ستة. الحكم على الرقم مش بالعين: بالكود اللي بيستشهد بيه وبالتسلسل.
>
> **قاعدة:** رقم أي بند في الباب الرابع بيتقرا من `docs/clause-index-ch4.tsv` بس — مش من صفحة. العنوان من الصفحة، الرقم من الفهرس، الصفحة من الفوتر. ولو الفهرس والصفحة اختلفوا، الصفحة هي اللي بتحكم والفهرس يتصحح.
>
> **قاعدة:** الرقم في الكود لازم يكون بترتيب التطبيق. لو هو بترتيب الطباعة، فهو غلط حتى لو بيطابق صفحة.

| البند | الحالة | استخدامات | صفحة مطبوعة | PDF | المدى | أول موضع |
|---|---|---|---|---|---|---|
| `6-8-2-4` | missing | 2 | — | — | 6-81 -> 6-89 | `apps/mobile_app/lib/seismic_engine.dart:822` |
| `6-6-1` | partly | 6 | — | — | — | `apps/mobile_app/lib/l10n.dart:115` |
| `4-2-2` | neighbour | 2 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/report/footing_pdf.dart:197` |
| `6-8-2-2` | neighbour | 2 | — | — | 6-81 -> 6-89 | `apps/mobile_app/lib/seismic_engine.dart:812` |
| `6-4-5` | neighbour | 1 | — | — | — | `apps/mobile_app/lib/column_guide.dart:197` |
| `6-2-1-3-2` | unaccounted | 23 | — | — | — | `apps/mobile_app/lib/l10n.dart:1940` |
| `6-3-1-9` | unaccounted | 23 | — | — | — | `apps/mobile_app/lib/beam_design.dart:57` |
| `4-3-1-3` | unaccounted | 14 | — | — | — | `apps/mobile_app/lib/l10n.dart:1398` |
| `4-3-1-3-2` | unaccounted | 14 | — | — | — | `apps/mobile_app/lib/l10n.dart:1943` |
| `6-4-6` | unaccounted | 14 | — | — | — | `apps/mobile_app/lib/charts_screen.dart:1450` |
| `8-8-2-2` | unaccounted | 14 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:53` |
| `6-3-1-8` | unaccounted | 13 | — | — | — | `apps/mobile_app/lib/beam_design.dart:53` |
| `8-8-2-4` | unaccounted | 13 | — | — | — | `apps/mobile_app/lib/l10n.dart:1583` |
| `6-2-2` | unaccounted | 10 | — | — | — | `apps/mobile_app/lib/l10n.dart:2079` |
| `6-3-1-7` | unaccounted | 9 | — | — | — | `apps/mobile_app/lib/beam_design.dart:74` |
| `6-8-1` | unaccounted | 9 | — | — | — | `apps/mobile_app/lib/seismic_engine.dart:5` |
| `6-8-2-1` | unaccounted | 8 | — | — | 6-81 -> 6-89 | `apps/mobile_app/lib/l10n.dart:1564` |
| `8-4-2-1-4` | unaccounted | 8 | — | — | — | `apps/mobile_app/lib/l10n.dart:1586` |
| `8-7-1` | unaccounted | 8 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:45` |
| `8-8-2-6` | unaccounted | 8 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:55` |
| `4-2-1` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/report/combined_footing_pdf.dart:369` |
| `6-3-1-2-6` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/family_verdict.dart:229` |
| `6-4-5-2` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:227` |
| `6-5-2-1-2` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:173` |
| `6-7-5-1-3` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:306` |
| `7-6-10` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:14` |
| `7-6-5` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:16` |
| `8-4-2-1-3` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:37` |
| `8-4-2-6` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:41` |
| `8-8-3-2` | unaccounted | 7 | — | — | — | `apps/mobile_app/lib/l10n.dart:1582` |
| `7-6-11` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:15` |
| `7-6-6` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:17` |
| `7-6-8` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:19` |
| `8-4-2-5` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:40` |
| `8-6-3-2` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/l10n.dart:1569` |
| `8-6-3-3` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/l10n.dart:1570` |
| `8-7-3-2-1` | unaccounted | 6 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:47` |
| `3-2-1-1` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/combination_engine.dart:1` |
| `6-5-2-1-1` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:176` |
| `6-5-2-2` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:172` |
| `6-7-1-2` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/combined_footing_engine.dart:471` |
| `6-8-1-1` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:46` |
| `7-5-3` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:10` |
| `7-6-9` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:20` |
| `8-7-3-2-2` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:48` |
| `8-7-3-3` | unaccounted | 5 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:50` |
| `3-5-3-10` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/footing_engine.dart:59` |
| `4-3-1-2-4` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:105` |
| `4-3-2` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:480` |
| `6-2-7-3-2` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/combined_footing_engine.dart:5` |
| `6-4-7` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/charts_screen.dart:750` |
| `6-5-1` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:57` |
| `6-5-3` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:204` |
| `6-7-4` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:278` |
| `7-6-7` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:18` |
| `8-4-1` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:34` |
| `8-4-1-1` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:35` |
| `8-4-1-4` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:36` |
| `8-4-2-2` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:39` |
| `8-7-3-2-4` | unaccounted | 4 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:49` |
| `4-2-2-1-2` | unaccounted | 3 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:533` |
| `4-2-2-1-3` | unaccounted | 3 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:534` |
| `4-3-1-1-1` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:302` |
| `6-1-3-3` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:296` |
| `6-2-1-3-3` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:295` |
| `6-2-5-6` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/l10n.dart:945` |
| `6-3-1-2` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/beam_span.dart:1` |
| `6-7-1-1` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/combined_footing_engine.dart:3` |
| `6-7-5-1-1` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:305` |
| `6-8-1-3` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:69` |
| `7-1-3` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:8` |
| `7-4-2` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:9` |
| `7-5-4` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:11` |
| `7-5-5` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:12` |
| `8-7-3` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:46` |
| `8-7-3-5-1` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:51` |
| `8-7-4` | unaccounted | 3 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:52` |
| `2-3-4-4` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/aggregate_engine.dart:527` |
| `3-5-3` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/footing_screen.dart:367` |
| `4-2-1-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:144` |
| `4-2-1-2-4` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:100` |
| `4-2-3-5` | unaccounted | 2 | — | — | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:280` |
| `4-2-7-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/pile_cap_engine.dart:1143` |
| `4-3-1-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:305` |
| `4-3-4` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_engine.dart:294` |
| `4-4-7-6` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:218` |
| `6-1-3-6` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/footing_engine.dart:713` |
| `6-4-5-1` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/column_guide.dart:116` |
| `6-5-2-2-1` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/guide_numbers.dart:41` |
| `6-5-3-3` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:204` |
| `6-7-4-4` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/pile_cap_engine.dart:1143` |
| `6-7-5` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:540` |
| `6-7-5-1-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:483` |
| `6-8-4-3` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/walls_engine.dart:286` |
| `7-3-3` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:353` |
| `7-3-3-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:353` |
| `7-5-6` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:13` |
| `8-1-2` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:33` |
| `8-4-2-7` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:42` |
| `8-7-3-2-3` | unaccounted | 2 | — | — | — | `apps/mobile_app/lib/seismic_engine.dart:791` |
| `3-2-2-6` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/ribbed_slab.dart:186` |
| `4-1-4-6` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/column_guide.dart:238` |
| `4-2-1-2-6` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:531` |
| `4-2-1-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:516` |
| `4-2-2-1-1` | unaccounted | 1 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:532` |
| `4-2-2-7-1` | unaccounted | 1 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:536` |
| `4-2-4-2` | unaccounted | 1 | — | — | 4-49 -> 4-55 | `apps/mobile_app/lib/report/pile_cap_pdf.dart:642` |
| `4-3-1-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:515` |
| `4-3-1-1-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:303` |
| `4-3-1-1-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/beam_guide.dart:304` |
| `4-3-1-3-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/layout_engine.dart:1909` |
| `6-1-3-8` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/flange_width.dart:13` |
| `6-12-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/column_interaction.dart:671` |
| `6-2-1-3-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/slab_engine.dart:100` |
| `6-2-1-3-4` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/layout_engine.dart:740` |
| `6-2-1-3-6` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:329` |
| `6-2-1-5-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/ribbed_slab.dart:19` |
| `6-2-5-7-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/footing_engine.dart:627` |
| `6-2-7-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/report/set_from_model.dart:361` |
| `6-4-5-4` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/column_guide.dart:187` |
| `6-4-6-4` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/column_guide.dart:156` |
| `6-5-1-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:57` |
| `6-5-1-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/influence/hall_frame_view.dart:87` |
| `6-5-2-2-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:284` |
| `6-6-2-4` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/influence/joint_shear.dart:215` |
| `6-7-2-3-4` | unaccounted | 1 | — | — | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:441` |
| `6-7-2-4-1` | unaccounted | 1 | — | — | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:453` |
| `6-7-2-4-2` | unaccounted | 1 | — | — | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:454` |
| `6-7-5-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/footing_guide.dart:518` |
| `6-8-4-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/walls_engine.dart:624` |
| `6-9-5-1` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:30` |
| `6-9-5-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:31` |
| `6-9-5-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/pending_clauses.dart:32` |
| `7-1-4` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/wind_engine.dart:39` |
| `8-4-3` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/seismic_engine.dart:1124` |
| `8-6-2-2-2` | unaccounted | 1 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:417` |
| `6-4-2` | mapped | 33 | 6-41 | 232 | — | `apps/mobile_app/lib/charts_screen.dart:1450` |
| `7-3-3-1` | mapped | 19 | 7-6 | 311 | — | `apps/mobile_app/lib/aggregate_engine.dart:20` |
| `4-2-4-1` | mapped | 16 | 4-49 | 129 | 4-49 -> 4-55 | `apps/mobile_app/lib/beam_design.dart:67` |
| `6-8-3-2` | mapped | 14 | 6-90 | 283 | — | `apps/mobile_app/lib/wall_engine.dart:52` |
| `6-8-3-5` | mapped | 8 | 6-92 | 285 | — | `apps/mobile_app/lib/wall_guide.dart:321` |
| `6-2-3` | mapped | 5 | 6-15 | 206 | — | `apps/mobile_app/lib/pending_clauses.dart:25` |
| `6-8-3-1` | mapped | 5 | 6-90 | 283 | — | `apps/mobile_app/lib/wall_guide.dart:428` |
| `4-2-2-1-4` | mapped | 4 | 4-21 | 101 | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:523` |
| `4-2-5-3-2` | mapped | 4 | 4-56 | 136 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/beam_guide.dart:364` |
| `6-7-2-2-5` | mapped | 4 | 6-70 | 261 | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:245` |
| `6-7-2-3-3` | mapped | 4 | 6-71 | 262 | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:123` |
| `4-2-2-1-5` | mapped | 3 | 4-21 | 101 | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:232` |
| `4-2-3-1` | mapped | 3 | 4-43 | 123 | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:280` |
| `4-2-5-2` | mapped | 3 | 4-53 | 133 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/beam_guide.dart:364` |
| `4-2-5-4` | mapped | 3 | 4-38 | 118 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/beam_guide.dart:364` |
| `6-7-2` | mapped | 3 | 6-69 | 260 | 6-69 -> 6-71 | `apps/mobile_app/lib/combined_footing_engine.dart:4` |
| `6-8-3-6` | mapped | 3 | 6-93 | 286 | — | `apps/mobile_app/lib/wall_guide.dart:417` |
| `6-9-5` | mapped | 3 | 6-97 | 290 | — | `apps/mobile_app/lib/pending_clauses.dart:29` |
| `4-2-2-1-6` | mapped | 2 | 4-23 | 103 | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:229` |
| `4-2-3-4` | mapped | 2 | 4-47 | 127 | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:280` |
| `6-7-2-2-2` | mapped | 2 | 6-70 | 261 | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:235` |
| `4-2-5` | mapped | 1 | 4-33 | 113 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/beam_guide.dart:364` |
| `6-7-2-3-2` | mapped | 1 | 6-71 | 262 | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:220` |
| `6-8-2-3-2` | mapped | 1 | 6-87 | 280 | 6-81 -> 6-89 | `apps/mobile_app/lib/pending_clauses.dart:28` |
| `6-8-3-4` | mapped | 1 | 6-92 | 285 | — | `apps/mobile_app/lib/wall_guide.dart:324` |
| `6-2-1-1-1` | read | 32 | — | — | — | `apps/mobile_app/lib/bar_schedules.dart:1541` |
| `6-2-1-3` | read | 23 | — | — | — | `apps/mobile_app/lib/bar_schedules.dart:1542` |
| `6-7-1` | read | 22 | 6-69 | 260 | — | `apps/mobile_app/lib/footing_engine.dart:39` |
| `6-2-1-2-3` | read | 21 | — | — | — | `apps/mobile_app/lib/family_verdict.dart:232` |
| `6-8-2-2-3` | read | 20 | 6-84 | 275 | 6-81 -> 6-89 | `apps/mobile_app/lib/app_state.dart:819` |
| `4-2-5-4-1` | read | 19 | — | — | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/bar_schedules.dart:425` |
| `6-2-1-2-2` | read | 18 | 6-4 | 195 | — | `apps/mobile_app/lib/l10n.dart:1941` |
| `6-2-1-2` | read | 16 | 6-4 | 195 | — | `apps/mobile_app/lib/bar_schedules.dart:1542` |
| `4-2-2-3` | read | 15 | 4-25 | 125 | 4-25 -> 4-32 | `apps/mobile_app/lib/combined_footing_engine.dart:73` |
| `6-2-2-3` | read | 15 | — | — | — | `apps/mobile_app/lib/ribbed_screen.dart:12` |
| `4-2-5-3-1` | read | 13 | — | — | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/beam_guide.dart:364` |
| `4-2-5-1` | read | 12 | 4-36 | 116 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/bar_schedules.dart:346` |
| `6-7-2-2-6` | read | 12 | — | — | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:278` |
| `6-6-2` | read | 11 | 6-65 | 256 | — | `apps/mobile_app/lib/portal_frame_engine.dart:53` |
| `4-2-5-3` | read | 10 | 4-48 | 128 | 4-33 -> 4-42, then 4-56 -> 4-58+ | `apps/mobile_app/lib/bar_schedules.dart:142` |
| `6-2-1-2-1` | read | 9 | 6-4 | 195 | — | `apps/mobile_app/lib/slab_guide.dart:77` |
| `6-2-2-1` | read | 9 | — | — | — | `apps/mobile_app/lib/ribbed_screen.dart:11` |
| `6-2-2-4` | read | 9 | — | — | — | `apps/mobile_app/lib/ribbed_screen.dart:198` |
| `6-2-2-2` | read | 7 | — | — | — | `apps/mobile_app/lib/ribbed_screen.dart:305` |
| `6-4-3` | read | 7 | — | — | — | `apps/mobile_app/lib/column_guide.dart:59` |
| `6-4-4` | read | 7 | — | — | — | `apps/mobile_app/lib/walls_engine.dart:487` |
| `6-7-2-3-1` | read | 7 | 6-71 | 262 | 6-69 -> 6-71 | `apps/mobile_app/lib/footing_guide.dart:118` |
| `6-8-2-3` | read | 7 | 6-86 | 279 | 6-81 -> 6-89 | `apps/mobile_app/lib/seismic_card.dart:487` |
| `4-2-2-2` | read | 5 | 4-25 | 125 | 4-25 -> 4-32 | `apps/mobile_app/lib/beam_guide.dart:535` |
| `4-2-3-2` | read | 5 | 4-43 | 123 | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:280` |
| `4-2-3-3` | read | 5 | 4-45 | 125 | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:280` |
| `4-2-3` | read | 4 | 4-43 | 123 | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | `apps/mobile_app/lib/beam_guide.dart:278` |
| `6-2-5` | read | 3 | — | — | — | `apps/mobile_app/lib/slab_guide.dart:314` |
| `6-5-3-6` | read | 3 | — | — | — | `apps/mobile_app/lib/l10n.dart:247` |
| `6-8-3-3` | read | 3 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:400` |
| `6-8-3-7` | read | 3 | — | — | — | `apps/mobile_app/lib/wall_guide.dart:428` |
| `4-2-2-1` | read | 2 | — | — | 4-25 -> 4-32 | `apps/mobile_app/lib/report/footing_pdf.dart:269` |
| `6-8-2-2-2` | read | 2 | 6-83 | 274 | 6-81 -> 6-89 | `apps/mobile_app/lib/wall_guide.dart:417` |
| `6-8-2-3-3` | read | 1 | 6-89 | 282 | 6-81 -> 6-89 | `apps/mobile_app/lib/influence/joint_shear.dart:25` |

## فهرس الباب الرابع

| البند | الصفحة | العنوان | المدى | الحالة |
|---|---|---|---|---|
| `4-2-1` | — | الباب الرابع يبدأ بالقص والانحناء - الفهرس الجزئي لسه ناقص من ص.٤-١ لص.٤-٢٤ | 4-1 | not indexed |
| `4-2-2-1-7` | 4-25 | مناطق عدم الاستمرارية (D-Regions) - item a permits strut-tie per 4-1-6; item b الكمرات ذات الفتحات في الجلد (Beams With Web Openings) | — | verified |
| `4-2-2` | — | قسم يبدأ ص.٤-٢٥ وينتهي ص.٤-٣٢ (PAGE WITHDRAWN: PDF 105 is p.4-25 but carries beam-column joints Eq [4-42]/[4-43], not this clause) | — | recheck - page assignment withdrawn |
| `4-2-2-1` | — | not read - subject unknown. The line before Slabs and Footings on p.4-25 is not this clause | — | not read |
| `4-2-2-2` | 4-25 | البلاطات والقواعد (Slabs and Footings) - heading at the foot of p.4-25, four digits read one by one at 1200 dpi: 4-2-2-2 | — | verified |
| `4-2-2-3` | — | القص الثاقب - Eq [4-44] q_up = Q_up/(b_o d), Eq [4-47-c] (PAGE WITHDRAWN: PDF 105 is p.4-25 but carries beam-column joints Eq [4-42]/[4-43], not this clause) | 4-25..4-31 | recheck - page assignment withdrawn |
| `4-2-2-4` | — | قص الاحتكاك - Eq [4-48-a], [4-48-b] (PAGE WITHDRAWN: PDF 105 is p.4-25 but carries beam-column joints Eq [4-42]/[4-43], not this clause) | — | recheck - page assignment withdrawn |
| `4-2-2-5` | 4-33 | الكوابيل القصيرة (Brackets and Corbels / Short Cantilevers) - CORRECTED from the code index; was wrongly recorded 4-2-5 | — | verified |
| `4-2-2-5-1` | 4-36 | وصلات الارتكاز المفصلية - Eq [4-54] - CORRECTED from the code index | — | verified |
| `4-2-2-6` | 4-37 | العناصر الخرسانية المركبة المعرضة لعزوم الانحناء - CORRECTED from the code index | — | verified |
| `4-2-2-6-3` | 4-38 | الشدات والركائز للعناصر الخرسانية القائمة - CORRECTED from the code index | — | verified |
| `4-2-2-6-4` | 4-38 | قوى القص الرأسية - CORRECTED from the code index | — | verified |
| `4-2-3` | 4-43 | حالة حد المقاومة القصوى في اللي - Ultimate Torsion Strength Limit State | 4-43..4-48 | verified |
| `4-2-3-1` | 4-43 | القطاعات الحرجة لعزوم اللي | — | verified |
| `4-2-3-2` | 4-43 | إجهادات القص الاعتبارية الناتجة عن عزوم لي - Eq [4-57] | — | verified |
| `4-2-3-3` | 4-45 | صلب التسليح اللازم لمقاومة إجهادات القص الناتجة عن عزوم لي مصحوبة بقوى قص - وجدول ٤-٥ | 4-45..4-46 | verified |
| `4-2-3-4` | 4-47 | إعادة توزيع عزوم اللي للمنشآت غير المحددة إستاتيكياً - Eq [4-64] | — | verified |
| `4-2-3-5` | 4-48 | — | — | not read |
| `4-2-3-5` | 4-48 | جساءة القطاع الخرساني في اللي - Eq [4-65-a], [4-65-b] - CORRECTED from the code index | — | verified |
| `4-2-4` | 4-49 | الارتكاز - Ultimate Bearing Strength | 4-49..4-55 | verified |
| `4-2-4-1` | 4-49 | الحد التصميمي الأقصى لحمل الارتكاز - 0.67 A1 f_cu/gamma_c sqrt(A2/A1) | — | verified |
| `4-2-5-2` | 4-53 | تثبيت صلب تسليح القص (البلوك التاني) - Eq 4-66, 4-2-5-1-b | — | verified |
| `4-2-5-3-2` | 4-56 | — | — | not read |
| `4-2-5-4` | 4-56 | توقف أسياخ التسليح للعزوم الموجبة (البلوك التاني) - Eq [4-69] | — | verified |

البنود اللي حالتها `not read` أو `not indexed` لسه مش مقروءة على الصفحة، ومحدش يبني عليها.

## تحذير: `4-2-5` مطبوع مرتين

**الرقم `4-2-5-x` لوحده ملتبس. استشهاد في العيلة دي من غير صفحته ممنوع.** البلوكين تحت مقروءين على الصفحة، وكل واحد بموضوع مختلف.

**البلوك الأول — ص.٤-٣٣ → ٤-٤٢**

| البند | الصفحة | الموضوع |
|---|---|---|
| `4-2-5` | ٤-٣٣ | الكوابيل القصيرة |
| `4-2-5-1` | ٤-٣٦ | وصلات الارتكاز المفصلية |
| `4-2-5-2` | ٤-٣٧ | العناصر الخرسانية المركبة المعرضة لعزوم الانحناء |
| `4-2-5-3` | ٤-٣٨ | الشدات والركائز للعناصر الخرسانية القائمة |
| `4-2-5-4` | ٤-٣٨ | المقاومة القصوى لقوى القص الرأسية |

**البلوك التاني — ص.٤-٤٨ → ٤-٥٨+**

| البند | الصفحة | الموضوع |
|---|---|---|
| `4-2-5-3` | ٤-٤٨ | جساءة القطاع الخرساني في اللي |
| `4-2-5-2` | ٤-٥٣ | تثبيت صلب تسليح القص |
| `4-2-5-3-2` | ٤-٥٦ | (قبل `4-2-5-4` على نفس الصفحة) |
| `4-2-5-4` | ٤-٥٦ | توقف أسياخ التسليح للعزوم الموجبة |

**اتنين `4-2-5-2`، واتنين `4-2-5-3`، واتنين `4-2-5-4`.** البلوكين ما يتدمجوش، والحكم على أي استشهاد بيتحدد بصفحته.

## العائلات — الرقم لوحده مش عنوان

| العيلة | المدى | عدد الصفحات |
|---|---|---|
| `4-2-2` | 4-25 -> 4-32 | — |
| `4-2-3` | 4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide) | — |
| `4-2-4` | 4-49 -> 4-55 | — |
| `4-2-5` | 4-33 -> 4-42, then 4-56 -> 4-58+ | — |
| `6-7-2` | 6-69 -> 6-71 | — |
| `6-8-2` | 6-81 -> 6-89 | — |

`4-2-5-2` مثلاً ممكن يبقى على أي صفحة من ٤-٣٥ لـ٤-٥٥. بادج بيوري الرقم من غير صفحة مش بيدل على حاجة في العيلة دي.

## ملاحظات مفتوحة

**ترتيب الباب الرابع:** `4-2-5` على ص.٤-٣٣ و`4-2-4` على ص.٤-٤٩ — الاتنين مقروءين على ١٢٠٠ dpi. الترتيب مش ماشي هنا، والأرقام زي المطبوعة. متصلحهاش.

**`6-8-2-4`:** رقم مش موجود. ٦-٨-٢ عنده ١ «عام» ص.٦-٨١ و٢ «محدودة» ص.٦-٨٢→٨٥ و٣ «كافية» ص.٦-٨٦→٨٩، وبعدهم ٦-٨-٣ «حوائط القص» ص.٦-٩٠. الصح: 6-8-2-3-2 (ج) ص.٦-٨٧ — ΣM_c ≥ ١٫٢ΣM_g [Eq 6-62]، والصفحة بتطبع 0.04A_g f_cu والكود بيقول A_c.

**`6-6-1`:** ص.٦-٦٤ «أنواع الوصلات» تصنّف الوصلات نوع (١) ونوع (٢) بطبيعة الأحمال — والتصنيف هو اللي الكود بيستشهد بيه، وده صح. ومفيش في البند ٦-٦-١ أي λ. الـλ موجودة في البند اللي بعده: **٦-٦-٢ ص.٦-٦٥** «λ = معامل تكبير الإجهاد في صلب التسليح ويؤخذ مساويا 1.0 لوصلات نوع (١) ويؤخذ مساويا 1.25 لوصلات نوع (II)» — يعني القيمة صح والبند غلط بواحد، وهي نفس الـ١٫٠٠/١٫٢٥ اللي على ص.٦-٨٥ (٦-٨-٢-٢-٤) وص.٦-٨٩ (٦-٨-٢-٣-٣).

