# The clauses the app cites, as the scan prints them

One row per clause: the number the app uses, the printed page it was read on,
the number as the page prints it, the clause text, what the index says, and
where the row's evidence came from.

A row is the record of a reading. A number without one stays on the pending list
in `apps/mobile_app/tool/citations.txt` and the app marks it. A title with a page
is not a row: it describes a clause, and the text is the clause.

`apps/mobile_app/tool/citecheck.py` reads this table. A number here that the
register does not call verified is a failure, because it would be a reading
nobody registered; the count of verified numbers with no row is printed so the
gap is visible without being an error.

| number | printed page | as printed | the text | index | evidence |
| --- | --- | --- | --- | --- | --- |
| 4-2-1-1-4 | ص.٤-٢ | — | the fourth item of 4-2-1-1: the design steel stresses must satisfy the cracking limit state, pointing at cl. 2-4-3. It says nothing about minimum steel | 4-2-1-1 runs items ١ to ١١ across pp.4-1 to 4-4; 4-2-1-2 does not start until p.4-4 | register, read at 600 dpi |
| 4-2-1-2 | ص.٤-٤ | ٢-١-٢-٤ | «القطاعات المعرضة لعزوم انحناء / Sections Subjected to Flexure». Lettered sub-clauses أ to ح, pp.4-4 to 4-10, with numbered items only under a letter | the heading is the page's, read with the clause under it | page read at 600 dpi |
| 4-2-2-3 | ص.٤-٢٥ | — | «يتم مقاومة القص الثاقب في البلاطات والقواعد وفقا لما يلي: أ. بواسطة الخرسانة فقط وبدون مشاركة من صلب التسليح…» | punching, not 4-2-4-2-3 which the code once carried | readings file |
| 4-2-5-1 | ص.٤-٥٠ | — | «طول التماسك» — the bond-length clause. Item و is the definition of the bundle's equivalent diameter φe that cl. 7-3-3-1 points at | the chapter 4 contents list prints it at p.4-50 and there is no 4-2-0 row in that index at all | index row + a 1600 dpi read of the 7-3-3-1 reference, which prints ٤ · ٢ · ٥ · ١ · و |
| 4-3-1-3 | ص.٤-٦٠ | — | «يجب أن تكون العناصر الإنشائية ذات خصائص جساءة كافية لمنع الترخيم والتشكلات التي تؤثر بالسلب على مظهر وكفاءة المنشأ…» | the span/depth family; -1 is «الكمرات والبلاطات ذات الاتجاه الواحد والكوابيل» | readings file |
| 4-3-1-3-1-2 | ص.٤-٦٢ | — | «α = ξ / (1 + 50 ρ′)» — the creep factor, Eq [4-73] printed with it | [4-73] belongs to this clause and not to 4-3-1-3-2, whose equation is [4-82] on p.4-66 | readings file |
| 4-3-1-3-2 | ص.٤-٦٦ | ٢-٣-١-٣-٤ | «يمكن الاستغناء عن حساب الترخيم للبلاطات ذات الاتجاهين… البحور أقل من ٦ متر… الحمل الحي بها لا يزيد عن ٥ كن/م²» | Eq [4-82] is printed with it | readings file |
| 6-2-1-1-1 | ص.٦-٣ | — | the slab's effective span: the greater of the clear span plus the slab thickness and 1.05 times the clear span, and never more than the centre-to-centre distance | 6-2-1-1 heads the effective-span family | register, read at 600 dpi |
| 6-3-1-6 | ص.٦-٣٧ | ٦-١-٣-٦ | «القطاعات الحرجة للعزوم وقوى القص» — (١) the support face for negative moment and the zero-shear section for positive; (٢) the shear critical section at the support face; (٣) half the effective depth from the face where the reaction presses | the page prints its groups reversed; the number is 6-3-1-6 in the 6-3-1 family | register, read at 250 dpi |
| 6-3-1-7 | ص.٦-٣٧ | ٧-١-٣-٦ | «يجب ألا يتعدى الطول غير المركزى فى الاتجاه العرضى… أ. للكمرات بسيطة الارتكاز أو المستمرة 40b أو 200b²/d أيهما أقل. ب. للكمرات الكابولية… 20b أو 80b²/d أيهما أقل» | «حد النحافة» — the lateral slenderness limit, not the span/depth ratio | readings file |
| 6-3-1-8 | ص.٦-٣٨ و٦-٣٩ | — | «عند تحديد المقاومة القصوى للكمرات على شكل حرف T أو L يقدر العرض الفعال في البلاطة بأصغر قيمة مما يلي:» | the effective flange width; the code's number was right and its label was one clause along | readings file |
| 6-3-1-9 | ص.٦-٣٩ | ٩-١-٣-٦ | «شروط عامة», six items. Item ٢: «يجب ألا يقل التسليح العلوى فى الشفة… عن ٠.٣٠ % من مساحة قطاع البلاطة… ولا تزيد المسافة بين أسياخ هذا التسليح على ٢٠٠ مم» | item ٢ is the one that carries a number | readings file |
| 6-5-1 | ص.٦-٥٨ | ١-٥-٦ | «تُعرف الحوائط على أنها أعضاء لوحية… البعد الأطول لقطاعها أكبر من خمسة أمثال البعد الأصغر، ولا يقل سمك الحائط عن ١٢٠ مم» | the definition clause the wall engines take the 120 mm from | readings file |
| 6-5-3 | ص.٦-٦٣ | ٣-٥-٦ | «…تُعتبر فى التصميم حوائط غير مسلحة، ويجب ألا تقل نسب التسليح بها عما هو وارد فى البند (٦-٥-٣-٧) كما يجب ألا يقل سمكها عن…» | the unreinforced-wall clause, and it points at 6-5-3-7 for the ratios | readings file |
| 6-7-1-3 | ص.٦-٦٩ | ٣-١-٧-٦ | item ٣ of 6-7-1: shrinkage and temperature steel 0.10 % of the concrete section and not less than 20 % of the main steel where the bars are perpendicular to the tension steel | 6-7-1 «اعتبارات عامة» carries items ١ to ٥ | register, read at 600 dpi |
| 6-8-2-1 | ص.٦-٨١ | ١-٢-٨-٦ | «يشترط في الإطارات المقاومة للزلازل أن تحقق عناصرها ما يلي: أ. ألا تزيد المسافة بين محور الكمرة ومنتصف قطاع العمود… على ربع بعد…» | the frame-geometry conditions, above the beam and column clauses | readings file |
| 6-8-2-2-2 | ص.٦-٨٤ | ٢-٢-٢-٨-٦ | the beam clause of the limited-ductility grade: stirrup limits h/4, 8 d_b, 24 d_s and 200 mm in (د), and min(h/2, 200) in (هـ) | the 200 is printed, and it is what separates this grade from the 150 of 6-8-2-3-1 | register, read at 250 dpi |
| 6-8-2-2-3 | ص.٦-٨٤ | ٣-٢-٢-٨-٦ | the columns of limited-ductility frames: confinement spacing the least of 8 d_b at f_y 420 and 6 d_b at 500, 24 d_s, and half the smaller column dimension | the same page numbers the adequate grade's version | register, read at 600 dpi |
| 6-8-2-3 | ص.٦-٨٦ | ٣-٢-٨-٦ | «…ولا يسمح باستخدام البلاطات المسطحة كعنصر من عناصر الإطارات ذات المطاولية الكافية» | the page's heading, above 6-8-2-3-1 and -2 | readings file |
| 6-8-2-3-1 | ص.٦-٨٦ | ١-٣-٢-٨-٦ | the beam clause of the adequate grade: the first link within 50 mm of the support face, the spacing the least of h/4, 8 d_b at 420, 6 d_b at 500, 24 d_s and 150 mm; the rest of the span min(h/2, 200) | item (د) computes the shear from the probable moments | register, read at 250 dpi |
| 6-8-2-3-2 | ص.٦-٨٧ | ٢-٣-٢-٨-٦ | «أ. لا يقل أصغر بعد لقطاع العمود عن ٣٠٠ مم ويفضل ألا تقل نسبة البعد الأصغر إلى البعد الأكبر… عن ٠.٤» — and the strong-column weak-beam order, sum M_c ≥ 1.2 sum M_g, is Eq [6-62] under item (ج) | this is the columns clause of the adequate grade, not the joints clause 6-8-2-4 of the limited one | readings file |
| 6-9-5 | ص.٦-٩٧ | ٥-٩-٦ | «تصميم الوصلات ومناطق الارتكاز» — three sub-clauses: force transfer, capacity by analysis or test, and different materials | no lambda of 1.25 is recorded on this page | register, read on the page |
| 7-3-3-1 | ص.٧-٦ (PDF 311) | ١-٣-٣-٧ | «الحد الأدنى للمسافات بين الأسياخ» … «حيث: a = القطر المكافئ للحزمة φe … أو مرة ونصف المقاس الاعتباري الأكبر للركام أو (المقاس الاعتباري الأكبر للركام + ١٥ مم) أيها أكبر. b = القطر الأكبر للأسياخ المفردة max φ أو القطر المكافئ للحزمة φe أو مرة ونصف المقاس الاعتباري الأكبر للركام أيها أكبر. c = الغطاء الخرساني…» | 7-3-3 «الحد الأدنى والأقصى»; its sibling 7-3-3-2 «الحد الأقصى» prints ٢-٣-٣-٧ on ص.٧-٧ (PDF 312) | page read at 600 dpi |

## Still to settle

**4-3-1-3's page.** The readings file records it on printed p.4-60; the register
records it on p.4-64. Both are in this repository and one of them is wrong. The
row above carries the readings file's page because that file holds the five-field
record, and the conflict is left standing rather than quietly resolved.

**The clause that defines φe — settled 2026-12-24: 4-2-5-1 item و.** A 1600 dpi
read of the reference prints five groups, ٤ · ٢ · ٥ · ١ · و, and the chapter 4
contents list has no 4-2-0 row anywhere, so a zero in that number has nothing to
come from. `lib/aggregate_engine.dart` now cites it on the definition.

**Where the letter sits.** A clause heading prints the letter first, as
«١-٣-٣-٧» does on p.7-6; an in-text reference prints it last, as «(٤-٢-٥-١-و)»
does on the same page. Both are one rule - the letter is a level - and the
position on the line is the page's typography, not the number. Reading a
position as a digit is how 7-3-3-1 became 7-3-2-3-1.

**4-2-5-1 and 4-2-5-3.** Both are cited in code with a page - `footing_engine.dart`
says «40 phi, cl. 4-2-5-1-ج p 4-51» and `bar_schedules.dart` says «4-2-5-3 item أ,
printed 4-54» - and both sit in the register's workbook group, which says the
number came from a cell and not from a page. A page in a code comment is a claim
by that file; it becomes a row here when the page is opened.
