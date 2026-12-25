#!/usr/bin/env python3
"""Every clause number the app cites, against every clause number we have read.

The failure this is built for is not a missing number, it is a number that
exists and means something else: slab_engine.dart cited 6-2-1-2-2 for the
one-way minimum thickness, 6-2-1-2-2 is «عزوم الانحناء» on the same page, and a
reader who follows it finds a real clause and assumes he misread.

What it does, and what it does not do
    It collects the clause-shaped tokens out of lib/ and sorts them into
    three piles: read (the token is in the verified set), mapped (the token is
    in the clause map but was not read on its page), and unaccounted (neither).
    It cannot tell you that a read clause means the wrong thing - only a page
    can. A pile of 29 "read" is 29 numbers that were read somewhere, not 29
    numbers that are cited for the right subject. Two of the eighteen neighbours
    were checked on their pages and were correct (4-2-2-3 and 6-4-3); one was
    cited for a subject its page does not carry (6-6-1). The tool sorts, the
    page decides.

    There is a fourth pile that this script can only carry, not compute: PARTLY.
    A citation can be right for one half of a clause and wrong for the other -
    6-6-1 classifies joints into type (1) and type (2), which is what the code
    cites it for, and carries no lambda at all, which is the other thing the
    same line attributes to it. That is invisible to any number comparison: the
    clause exists, the page is right, and half the sentence is still wrong. The
    PARTLY set below is read by hand and lives here so it is not lost.

    The fifth pile is MISSING, and it is the worst of the five. A number that
    does not exist at all sends the reader to nothing: he cannot find the clause,
    so he cannot find out that the code means something else. 6-8-2-4 is the
    first one - seismic_engine.dart cites it for the strong-column rule, and the
    rule is item ج of 6-8-2-3-2 on p.6-87. The entry carries the correct number,
    because the tool's job is not to say "wrong", it is to say "the right one".

    Before you write a PARTLY or a MISSING entry, read the clause before it and
    the clause after it. 6-6-1 does not carry lambda and 6-6-2, one clause along
    on p.6-65, does: "lambda = 1.0 for type (1) joints and 1.25 for type (II)".
    "The clause is right and the number is not in it" is not evidence that the
    number is nowhere - it is evidence that you have not read the next clause.
    6-6-2 p.6-65 is the primary source for lambda; 6-8-2-2-4 p.6-85 and
    6-8-2-3-3 p.6-89 say which ductility degree is which joint type.

    Two checks before any verdict on a number, both learned the hard way:
    (1) Look for the book citing itself. On p.4-24 item (ي) sends shear friction
    to (4-2-2-4), which is where it actually is on p.4-32 - that one line
    settles 4-2-2-x against 4-2-4-x. A printed code does not cite a clause that
    does not exist, so an internal cross-reference outranks any crop.
    (2) Compare the glyph, not the zoom. 4-2-4 is bearing on p.4-49, so the
    p.4-25 family cannot also be 4-2-4-x. Zooming harder does not separate ٢
    from ٤; another page that fixes the number does.

    And when two readings disagree, do not let one become "the confirmed one"
    because several sources agree on it. On p.4-49 the page title, the sub-clause
    4-2-4-1 and four app files citing "4-2-4-1, p.4-49" all say 4 - and all three
    readings come from the same glyph, so they are one reading of one number, not
    three confirmations. Three readings of one number is still one reading.

    Order of work: neighbours before unaccounted. A neighbour is one step from
    a clause we have read, which is the shape of the 6-2-1-2-1 / 6-2-1-2-2
    mistake and the likeliest place for a citation that points at a real clause
    with the wrong subject. An unaccounted number is at least known to be
    unchecked. Within each pile, largest use count first.

Usage
    python3 audit_citations.py [repo_root] [--tsv OUT]
"""
import json
import os
import re
import sys

ARABIC = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
# Read by hand, on the page. A clause whose citation is right for part of what
# the code says and wrong for the rest. Not computable: two clauses can be one
# step apart, both exist, and the citation still points at the wrong half.
PARTLY = {
    '6-6-1': 'ص.٦-٦٤ «أنواع الوصلات» تصنّف الوصلات نوع (١) ونوع (٢) بطبيعة '
             'الأحمال — والتصنيف هو اللي الكود بيستشهد بيه، وده صح. ومفيش في '
             'البند ٦-٦-١ أي λ. الـλ موجودة في البند اللي بعده: **٦-٦-٢ ص.٦-٦٥** '
             '«λ = معامل تكبير الإجهاد في صلب التسليح ويؤخذ مساويا 1.0 لوصلات '
             'نوع (١) ويؤخذ مساويا 1.25 لوصلات نوع (II)» — يعني القيمة صح والبند '
             'غلط بواحد، وهي نفس الـ١٫٠٠/١٫٢٥ اللي على ص.٦-٨٥ (٦-٨-٢-٢-٤) '
             'وص.٦-٨٩ (٦-٨-٢-٣-٣).',
}

# Read on the page, ٢٥ ديسمبر ٢٠٢٦, in the 445-page ECP 203/2025 copy the user
# sent. One line per number: the printed page, and what the page says the clause
# is. The printed groups are mirrored in chapter 6 - «٢-١-٢-٥-٦» is 6-5-2-1-2 -
# so each entry names the printed form it was read from.
READ = {
    '6-2-1-5-2': 'ص.٦-١٣ (PDF 204). المطبوع «٢-٥-١-٢-٦» = «البلاطات المستطيلة '
                 'ذات الاتجاهين»: توزيع الحمل المركز على العرض الفعال، وEq '
                 '[6-13a]/[6-13b] و[6-14] و[6-15] للعرض الأقصى في الاتجاهين.',
    '6-2-2': 'ص.٦-١٤ (PDF 205). المطبوع «٢-٢-٦» = «البلاطات ذات الأعصاب '
             'والقوالب المفرغة Hollow Block Slabs»: شروط الأعصاب (ب ≤ ١٠٠ مم، '
             'ص ≥ ٥٠ مم، خلوص ≥ ٧٠٠ مم) و«١-٢-٢-٦ عام» و«٢-٢-٢-٦ البلاطات ذات '
             'الأعصاب في الاتجاه الواحد».',
    '6-2-5-6': 'ص.٦-٢٦ (PDF 217). المطبوع «٦-٥-٢-٦» = «الأحمال التصميمية المؤثرة '
               'على كمرة الحافة»: الحمل الكلي على كمرة الحافة + رد فعل الباكية، '
               'وحساب مقاومة الحافة بالمعادلة (٦٤-٤) مع إعادة توزيع العزم (١٠-٦).',
    '6-2-5-7-3': 'ص.٦-٣١ (PDF 222). المطبوع «٣-٧-٥-٢-٦» = حساب إجهادات القص '
                 'الإجمالية للبلاطة المسطحة والأعمدة بالطريقة المبسطة: Eq [6-25] '
                 'q = Q·β/(b₀·d)، وβ = ١٫١٥ داخلية و١٫٣٠ طرفية و١٫٥٠ ركنية.',
    '6-3-1-2': 'ص.٦-٣٤ (PDF 225). المطبوع «٢-١-٣-٦» = «البحر الفعال» للكمرات: '
               'البحور البسيطة (المسافة بين الركائز أو البحر الخالص + العمق أو '
               '١٫٠٥ البحر الخالص، الأقل)، والمستمرة، والكوابيل.',
    '6-4-5-2': 'ص.٦-٤٥ (PDF 236). المطبوع «٢-٥-٤-٦» = «الأعمدة النحيفة في المباني '
               'المقيدة جانبيًا»، أولًا: العزوم الإضافية الناتجة عن الانبعاج '
               'M_add = P·δ، Eq [6-36].',
    '6-4-6': 'ص.٦-٥٠ (PDF 241). المطبوع «٦-٤-٦» = «الأعمدة المعرضة لعزوم انحناء '
             'مزدوجة حول محوري القطاع Biaxially Loaded Columns»: «١-٦-٤-٦ عام»، '
             'والطرق البديلة «٢-٦-٤-٦» مع Eq [6-42] و[6-43] بمعامل β من جدول '
             '(٦-١٢-٦) أو شكل (٦-٢٥-٦).',
    '6-4-7': 'ص.٦-٥٥ (PDF 246). المطبوع «٧-٤-٦» = «تفاصيل وملاحظات»: الحد الأدنى '
             'للتسليح الطولي ٠٫٨٪ (أو ٠٫٦٪ بمعامل النحافة λ)، وEq [6-48] '
             '0.25+0.015λ₁ وللقطاعات المستطيلة Eq [6-49] 0.25+0.052λ_b؛ '
             'والأقصى ٤٪ وسطية و٥٪ طرفية و٦٪ ركنية و٨٪ عند الوصلات.',
    '6-5-2-1-2': 'ص.٦-٦٠ (PDF 251). المطبوع «٢-١-٢-٥-٦» = «الطريقة المبسطة '
                 'لتصميم الحوائط المسلحة ذات قطاع مستطيل مصمت» وشروطها أ، ب، ج، '
                 'ومعادلتها Eq [6-56] على ص.٦-٦١.',
    '7-4-2': 'ECP 201 (٢٠١٢)، ص.٨٦. المطبوع «٢-٤-٧» = «تؤخذ قيم V من جدول '
             '(7-1) وذلك تبعاً لموقع المبنى»، والجدول يعطي السرعات الأساسية '
             '٣٠/٣٣/٣٦/٣٩/٤٢ م/ث حسب الموقع. وبنده الأم 7-4 «ضغط الرياح الأساسي '
             'q» ص.٨٥ مع Eq (7-4) q = 0.5×10⁻³ ρV² C_t C_s.',
    '7-6-5': 'ECP 201 (٢٠١٢)، ص.٩٦. المطبوع «٥-٦-٧» = «الأسوار ولوحات '
             'الإعلانات»: القوة الكلية من المعادلة (7-3) بمعامل C_f من شكل '
             '(7-7) — ١٫٢ و١٫١ للأسوار المرتكزة على الأرض، و٢٫٠ و١٫٣ و١٫١٥ '
             'للمرتفعة عن الأرض.',
    '4-3-4': 'ص.٤-٦٧. المطبوع في صفحة المحتويات (و): «٤-٣-٤ الحالات التي يمكن '
              'الاستغناء فيها عن إجراء حسابات حالة حد التشريح في سطح العنصر '
              'المعرض للشد». **تصحيح**: كنت مسجّله absent بالفهرس، والفهرس ساقط '
              '4-3-4 و4-3-5 و4-3-6 و4-3-7 (المحتويات بتحطهم على ص.٤-٦٧ و٤-٧٣). '
              'الحكم من المحتويات المطبوعة مش من الفهرس المشتق.',
    '4-2-1': 'ص.٤-١ (PDF 81). المطبوع «١-٢-٤» = «حالة حد المقاومة القصوى لعزوم '
             'انحناء أو قوى لامركزية Ultimate Strength Limit State: Flexure or '
             'Eccentric Force»، وتحتها «١-١-٢-٤ الفروض الأساسية والاعتبارات '
             'العامة».',
    '4-3-2': 'ص.٤-٦٦ (PDF 146). المطبوع «٢-٣-٤» = «حالات حدود التشخير Limit '
             'States of Cracking»، وتحتها «١-٢-٣-٤ العوامل التي تؤثر على عرض '
             'الشروخ» و«٢-٢-٣-٤ استيفاء حالة حد التشخير».',
    '6-7-4': 'ص.٦-٧٥ (PDF 266). المطبوع «٤-٧-٦» = «البلاطات الخرسانية المرتكزة '
             'على التربة Concrete slabs on grade»: «١-٤-٧-٦ عام» وتصنيف البلاطات '
             'أ إلى د، و«٢-٤-٧-٦ بدون تسليح» و«٣-٤-٧-٦ تسليح للانكماش والحرارة».',
    '6-7-4-4': 'ص.٦-٧٦ (PDF 267). المطبوع «٤-٤-٧-٦» = «البلاطات الخرسانية '
               'المسلحة»: التصميم بطريقة المقاومة القصوى مع أدنى نسبة تسليح، '
               'وEq [6-61b] μ = 0.3 f_ctr / f_y.',
    '6-7-5': 'ص.٦-٧٧ (PDF 268). المطبوع «٥-٧-٦» = «الأساسات المعرضة لأحمال '
             'الزلازل»: «١-٥-٧-٦ القواعد وأساسات اللبشة وهامات الخوازيق» و'
             '«٢-٥-٧-٦ الميدات والبلاطات المرتكزة على التربة» و«٣-٥-٧-٦ الخوازيق».',
    '6-5-2-2': 'ص.٦-٦١ (PDF 252). المطبوع «٢-٢-٥-٦» = «أدنى وأقصى نسبة تسليح» '
               'للحوائط، وتحتها «١-٢-٢-٥-٦ التسليح الرأسي» بنسب ٠٫٠٨٪/٠٫٤٥٪ '
               'و٠٫١٥٪/٠٫١٨٪ حسب f_cu وحد أدنى ٠٫٤٠٪.',
}

# Read by hand, on the page. The number is not printed, but the equation or the
# table the file applies is printed on a page, and it matches the code word for
# word. Stronger than a subject candidate and weaker than a reading: the number
# still has to be read, the content is already settled. ٢٤ ديسمبر page reads.
MAPPED_BY_EQUATION = {
    '6-8-4-3': 'الرقم مش مطبوع، والبند اللي وراه مقروء: 6-8-3-5 «مقاومة القص '
               'لحوائط القص» ص.٦-٩٢ (PDF 285)، وعليها Eq [6-65] q_umax = '
               '(0.9α_c √(f_cu/γ_c) + μ_st f_y/γ_s) ≤ 0.55 √(f_cu/γ_c) — وهي '
               'نفس المعادلة اللي walls_engine.dart:286 بيطبّقها.',
    '6-2-7-3': 'الرقم مش مطبوع، والبند اللي وراه مقروء: 6-7-2-3 ص.٦-٧٤، وعليها '
               'Eq [6-60a] K_r = E_c I_b / (E_soil b³) وEq [6-60b] β = '
               '(K b / 4 E_c I_b)^(1/4) — ودي المعادلات اللي ملفات القواعد '
               'المشتركة بتطبّقها. ودليل مساند: فهرس الباب السادس بيوقف أبناء '
               '6-2 عند 6-2-5-10 ص.٦-٣٢، يعني 6-2 ملهوش 6-2-7.',
}

# Read by hand. The link to the real clause is by SUBJECT only: no page prints
# the number and no equation pins it. A candidate is a number to read, not a
# number that is settled.
CANDIDATE = {
    '6-8-4-1': 'الرقم مش مطبوع. الربط بالموضوع: مقاومة انحناء حائط قص = 6-8-3-4 '
               'ص.٦-٩٢، والصفحة مقروءة. محتاج قراءة رقم، مش قراءة موضوع.',
    '6-2-7-3-2': 'ابن لرقم مش مطبوع. نفس الصفحة ونفس الاستدلال بتاع 6-2-7-3: '
                 'البند هو 6-7-2-3 ص.٦-٧٤، والـ-2 تحته هو الشرط التاني من '
                 'شرطيه. مرشّح بالموضوع، مش قراءة رقم.',
}

# Read by hand, on the page. The number is not in the print at all, and the page
# that proves it was read: 4-1 «اعتبارات عامة» عنوان مفرد على ص.٤-١ و4-2 بيبدأ
# على نفس الصفحة، فمفيش أبناء مرقّمين تحت 4-1.
ABSENT_READ = {
    '6-1-3-3': 'الرقم مش مطبوع: ص.٦-١ (PDF 192) بتفتح «١-٦ اعتبارات عامة» = 6-1 '
               'ببنود حرفية أ، ب، ج… وص.٦-٢ (PDF 193) بتكمّل البنود ك، ل، م، ن '
               'وبعدها مباشرة «٢-٦ البلاطات» = 6-2. يعني 6-1 ملوش بنود مرقّمة '
               'خالص، وفهرس الباب السادس الكامل مالوش صف 6-1-x. فـ6-1-3-3 '
               'استشهاد لبند مش مطبوع.',
    '6-7-1-1': 'الرقم مش مطبوع: ص.٦-٦٩ (PDF 260) بتطبع «١-٧-٦ اعتبارات عامة» = '
               '6-7-1 وتحتها بنود مرقّمة ١ إلى ٥ مش بنود فرعية، وبعدها مباشرة '
               '«٢-٧-٦ القواعد والهامات المنفصلة» = 6-7-2. فـ6-7-1 ملوش -1، '
               'والاستشهاد به يعني البند 6-7-1 نفسه.',
    '6-2-1-3-1': 'الرقم مش مطبوع، ودليل الصفحتين: ص.٦-٦ (PDF 197) بتطبع '
                 '«٣-١-٢-٦ التسليح» = 6-2-1-3 وتحتها بنود مرقّمة ١، ٢… مش بند '
                 '«عام»؛ وص.٦-٧ (PDF 198) بتبدأ مباشرة بـ«٢-٣-١-٢-٦ البلاطات '
                 'المصممة المستطيلة ذات الاتجاهين» = 6-2-1-3-2. يعني 6-2-1-3 '
                 'ملوش -1 مطبوع، والفهرس اللي قال «عام ص.٦-٧» غلط.',
    '4-1-4-6': 'الرقم مش موجود، ودليل الصفحة: ص.٤-١ (PDF 81) بتطبع 4-1 '
               '«اعتبارات عامة» وبعدها 4-2 «حالة حد المقاومة القصوى» و4-2-1 '
               '«حالة حد المقاومة القصوى لعزوم انحناء» على نفس الصفحة — '
               '4-1 ملوش أبناء مرقّمين.',
}

# Read by hand. Nothing settles these yet: no page read, no index row, and no
# equation to map them to. They stay here so they are counted, not forgotten.
UNVERIFIED = {
    '4-4-7-6': 'لسه مش متحقق: آخر صفحة في الباب الرابع ما اتقرتش. ص.٤-٦٧ نصها '
               'فاضي وبتقرا كأنها آخر الباب، وص.٤-٦٨ لسه فيها جدول (٤-١١) بتاع '
               'الباب الرابع — فالباب مكمّل، ومحله الحقيقي لسه ما اتقريش.',
    '6-12-1': 'مش بند: «Table 6-12-1» اسم جدول في column_interaction.dart:671، '
              'والفهرس بيوقف عند 6-11-3 ص.٦-١٠٤ — الباب السادس ملوش 6-12.',
}

# Read by hand, on the page. A clause number that does not exist anywhere in
# the code: 6-8-2 has -1 general, -2 limited, -3 adequate, and 6-8-3 follows on
# p.6-90. There is no fourth. The value is the number that should be cited.
MISSING = {
    '6-8-2-4': 'رقم مش موجود. ٦-٨-٢ عنده ١ «عام» ص.٦-٨١ و٢ «محدودة» ص.٦-٨٢→٨٥ '
               'و٣ «كافية» ص.٦-٨٦→٨٩، وبعدهم ٦-٨-٣ «حوائط القص» ص.٦-٩٠. '
               'الصح: 6-8-2-3-2 (ج) ص.٦-٨٧ — ΣM_c ≥ ١٫٢ΣM_g [Eq 6-62]، '
               'والصفحة بتطبع 0.04A_g f_cu والكود بيقول A_c.',
}

TOKEN = re.compile(r'(?<![\d\-.])([2-8](?:-\d{1,2}){1,4})(?![\d\-.])')


# States, worst first:
#   missing        the clause number does not exist in the printed code
#   partly         the clause exists but covers only part of what the code uses it for
#   neighbour      the clause exists with a different subject
#   content-only   the page carries the governing content, but the clause heading
#                  was not seen - accurate, and weaker than verified
#   verified       heading seen on the page at readable resolution
FAMILY_RANGE = {
    '4-2-2': '4-25 -> 4-32',
    '4-2-4': '4-49 -> 4-55',
    '4-2-5': '4-33 -> 4-42, then 4-56 -> 4-58+',
    '4-2-3': '4-43 -> 4-48 (4-43, 4-46, 4-47 page-read; 4-45 and 4-48 still from beam_guide)',
    '6-8-2': '6-81 -> 6-89',
    '6-7-2': '6-69 -> 6-71',
}


def family_of(tok):
    best = ''
    for k in FAMILY_RANGE:
        if (tok == k or tok.startswith(k + '-')) and len(k) > len(best):
            best = k
    return best


def latin(s):
    return s.translate(ARABIC)


def verified(repo):
    """Clause numbers whose text was read on a page, from the two records."""
    out = set()
    cit = os.path.join(repo, 'guide', 'CITATIONS-VERIFIED.md')
    if os.path.exists(cit):
        for line in open(cit, encoding='utf-8'):
            if not line.startswith('|'):
                continue
            cells = line.split('|')
            if len(cells) < 3:
                continue
            for m in TOKEN.finditer(latin(cells[1])):
                out.add(m.group(1))
    return out


def mapped(repo):
    """Clause numbers the clause map carries, read or not."""
    out = set()
    p = os.path.join(repo, 'apps', 'mobile_app', 'tool',
                     'clause-pages-203-2025.txt')
    if os.path.exists(p):
        for line in open(p, encoding='utf-8'):
            if line.startswith('#') or '|' not in line:
                continue
            head = latin(line.split('|')[0].strip())
            if TOKEN.fullmatch(head):
                out.add(head)
    return out


OTHER_CODE_CHAPTERS = {
    'wind_engine.dart': {'7'},
    'wind_special.dart': {'7'},
    'wind_card.dart': {'7'},
    'wind_screen.dart': {'7'},
    'pending_clauses.dart': {'7'},
}


def scan(repo):
    hits = {}
    lib = os.path.join(repo, 'apps', 'mobile_app', 'lib')
    for root, _dirs, files in os.walk(lib):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            path = os.path.join(root, f)
            for n, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
                for m in TOKEN.finditer(latin(line)):
                    t = m.group(1)
                    if t.split('-')[0] in OTHER_CODE_CHAPTERS.get(f, set()):
                        continue
                    if any(t == p or t.startswith(p + '-')
                           for p in ECP202_FILES.get(f, ())):
                        continue
                    hits.setdefault(t, []).append(
                        '%s:%d' % (os.path.relpath(path, repo), n))
    return hits


def neighbour(t, v):
    """True when a clause one step away in the last group has been read."""
    parts = t.split('-')
    try:
        last = int(parts[-1])
    except ValueError:
        return False
    for d in (-1, 1):
        if last + d < 0:
            continue
        other = '-'.join(parts[:-1] + [str(last + d)])
        if other in v:
            return True
    return False


REGISTER = os.path.join('apps', 'mobile_app', 'tool', 'citations.txt')
# The groups the register sorts a number into, and what each one claims.
REGISTER_GROUPS = ('verified', 'absent', 'pending', 'unverified', 'candidate',
                   'mapped-by-equation', 'ecp202')
# A file whose own citation declares the 202 book for a number: ECP 202 is the
# soil code, not 203. A 203 register cannot settle a 202 number, and counting it
# as a 203 gap reads a real clause as a missing one.
ECP202_FILES = {
    'footing_engine.dart': ('3-5-3',),
    'footing_screen.dart': ('3-5-3',),
    'pending_clauses.dart': ('3-5-3',),
}


def register(repo):
    """The register's own verdict on each number, group by group.

    This is the difference between a list of everything unread and a list of
    what nobody is waiting to read. The register is the app's record: a number
    is verified when its clause was read on a page, absent when the print does
    not carry it and the entry says why, and pending when it is cited and
    nobody has read it yet. All of those are accounted for. Only a number that
    sits in no group at all is unaccounted, and that is the pile this tool
    exists to empty: 127 on the tree before the register was read, 0 after.
    """
    groups = {g: set() for g in REGISTER_GROUPS}
    reasons = {}
    cur = None
    path = os.path.join(repo, REGISTER)
    if not os.path.exists(path):
        return groups, reasons
    for raw in open(path, encoding='utf-8'):
        s = raw.strip()
        if not s:
            continue
        if s.startswith('#'):
            body = s.lstrip('#').strip()
            low = body.lower()
            for g in REGISTER_GROUPS:
                if low == g or low.startswith(g + ' ') or low.startswith(g + ' -'):
                    cur = g
                    reasons.setdefault(g, body)
                    break
            continue
        if TOKEN.fullmatch(s) and cur:
            groups[cur].add(s)
    return groups, reasons


def main():
    repo = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith('-') else '.'
    tsv = None
    if '--tsv' in sys.argv:
        tsv = sys.argv[sys.argv.index('--tsv') + 1]
    report = None
    if '--report' in sys.argv:
        report = sys.argv[sys.argv.index('--report') + 1]
    v, m = verified(repo), mapped(repo)
    reg, reasons = register(repo)
    hits = scan(repo)
    rows = []
    for t, where in hits.items():
        groups = t.count('-') + 1
        if groups < 3:
            # Two groups is an equation or a table far more often than a clause:
            # 4-82, 4-66, 6-56, 2-25. Kept apart so the clause pile stays useful.
            pile = 'eq-or-table'
        elif t in PARTLY:
            pile = 'partly'
        elif t in MISSING:
            pile = 'missing'
        elif t in READ:
            pile = 'read'
        elif t in MAPPED_BY_EQUATION:
            pile = 'mapped-by-equation'
        elif t in CANDIDATE:
            pile = 'candidate'
        elif t in ABSENT_READ:
            pile = 'absent'
        elif t in UNVERIFIED:
            pile = 'unverified'
        elif t in v or t in reg['verified']:
            pile = 'read'
        elif t in reg['absent']:
            pile = 'absent'
        elif t in reg['pending']:
            pile = 'pending'
        elif t in reg['unverified']:
            pile = 'unverified'
        elif t in reg['candidate']:
            pile = 'candidate'
        elif t in reg['mapped-by-equation']:
            pile = 'mapped-by-equation'
        elif t in reg['ecp202']:
            pile = 'ecp202'
        elif t in m:
            pile = 'mapped'
        else:
            # A neighbour is a clause one step from a read one. That is the
            # shape of the 6-2-1-2-1 / 6-2-1-2-2 mistake: not a wrong number,
            # the right page and the next clause along.
            pile = 'neighbour' if neighbour(t, v) else 'unaccounted'
        rows.append((pile, len(where), t, where[0]))
    order = {'missing': 0, 'partly': 1, 'neighbour': 2, 'unaccounted': 3,
             'absent': 4, 'unverified': 5, 'candidate': 6, 'mapped-by-equation': 7,
             'pending': 8, 'ecp202': 9, 'mapped': 10, 'read': 11, 'eq-or-table': 12}
    rows.sort(key=lambda r: (order[r[0]], -r[1], r[2]))
    counts = {k: sum(1 for r in rows if r[0] == k) for k in order}
    print('distinct clause-shaped tokens in lib/: %d' % len(rows))
    for k in ('missing', 'partly', 'neighbour', 'unaccounted', 'absent',
              'unverified', 'candidate', 'mapped-by-equation', 'pending',
              'ecp202', 'mapped', 'read', 'eq-or-table'):
        print('  %-12s %3d' % (k, counts[k]))
    print()
    print('neighbour and unaccounted, with 3+ groups, are the clause pile.')
    print('eq-or-table is listed last and is not this check\'s business.')
    print()
    for pile, n, t, first in rows:
        if pile == 'eq-or-table':
            continue
        if pile == 'read' and t not in READ:
            continue
        print('%-11s %4d uses  %-14s %s' % (pile, n, t, first))
        if pile == 'partly':
            print('            %s' % PARTLY[t])
        if pile == 'missing':
            print('            %s' % MISSING[t])
        hand = (READ.get(t) or MAPPED_BY_EQUATION.get(t) or CANDIDATE.get(t)
                or ABSENT_READ.get(t) or UNVERIFIED.get(t))
        if hand:
            print('            %s' % hand)
        elif pile in ('absent', 'pending'):
            why = reasons.get(pile, '')
            if why:
                print('            %s' % why)
    if tsv:
        with open(tsv, 'w', encoding='utf-8') as fh:
            fh.write('pile\tuses\tclause\tfirst site\n')
            for pile, n, t, first in rows:
                fh.write('%s\t%d\t%s\t%s\n' % (pile, n, t, first))
        print('\nwrote', tsv)
    if report:
        pages = {}
        mp = os.path.join(repo, 'apps', 'mobile_app', 'tool',
                          'clause-pages-203-2025.txt')
        if os.path.exists(mp):
            for line in open(mp, encoding='utf-8'):
                if line.startswith('#') or '|' not in line:
                    continue
                cells = [c.strip() for c in line.split('|')]
                if len(cells) >= 3 and TOKEN.fullmatch(latin(cells[0])):
                    pages[cells[0]] = (cells[1], cells[2])
        with open(report, 'w', encoding='utf-8') as fh:
            fh.write('# حالة كل بند بيستشهد بيه التطبيق\n\n')
            fh.write('مولّد بـ`guide/tools/audit_citations.py --report`. '
                     'متعدّلش بإيدك.\n\n')
            fh.write('> **قاعدة:** الترتيب المطبوع مش حجة. الرقم يتحقق من الفهرس الرسمي. العكس أداة بتوصل للفهرس، مش قانون. ولو الرقم مش في الفهرس، يبقى غير محدد — مش صح ولا غلط.\n>\n')
            fh.write('> **قاعدة:** لا ربط صفحة ببند قبل قراءة فوتر الصفحة، '
                     'ولا استشهاد من غير فوتر.\n>\n'
                     '> **قاعدة:** الرقم من غير صفحة مش عنوان.\n>\n'
                     '> **قاعدة:** البند اللي حالته `recheck` أو `content-only` '
                     'أو `OPEN` ما يتبنيش عليه تصحيح في التطبيق.\n>\n'
                     '> **قاعدة:** البند اللي مش مطبوع في الطبعة المعتمدة ما ينفعش '
                     'يبقى استشهاد — ينفع يبقى ملاحظة تقول إنه مش مطبوع.\n>\n'
                     '> **قاعدة:** رقم بيطلع أربع مجموعات — فكّر خمسة. وبيطلع خمسة — فكّر '
                     'ستة. الحكم على الرقم مش بالعين: بالكود اللي بيستشهد بيه وبالتسلسل.\n>\n'
                     '> **قاعدة:** رقم أي بند في الباب الرابع بيتقرا من `docs/clause-index-ch4.tsv` '
                     'بس — مش من صفحة. العنوان من الصفحة، الرقم من الفهرس، الصفحة من الفوتر. '
                     'ولو الفهرس والصفحة اختلفوا، الصفحة هي اللي بتحكم والفهرس يتصحح.\n>\n')
            fh.write('> **قاعدة:** الرقم في الكود لازم يكون بترتيب التطبيق. لو هو بترتيب '
                     'الطباعة، فهو غلط حتى لو بيطابق صفحة.\n\n')
            fh.write('| البند | الحالة | استخدامات | صفحة مطبوعة | PDF | المدى | أول موضع |\n')
            fh.write('|---|---|---|---|---|---|---|\n')
            for pile, n, tok, first in rows:
                if pile == 'eq-or-table':
                    continue
                pg, pdf = pages.get(tok, ('—', '—'))
                fam = family_of(tok)
                rng = FAMILY_RANGE.get(fam, '—')
                fh.write('| `%s` | %s | %d | %s | %s | %s | `%s` |\n'
                         % (tok, pile, n, pg, pdf, rng, first))
            idx = os.path.join(repo, 'apps', 'mobile_app', 'tool',
                               'chapter4-index.tsv')
            if os.path.exists(idx):
                fh.write('\n## فهرس الباب الرابع\n\n')
                fh.write('| البند | الصفحة | العنوان | المدى | الحالة |\n|---|---|---|---|---|\n')
                for line in open(idx, encoding='utf-8'):
                    if line.startswith('#') or not line.strip():
                        continue
                    c = [x.strip() for x in line.rstrip('\n').split('\t')]
                    while len(c) < 5:
                        c.append('')
                    fh.write('| `%s` | %s | %s | %s | %s |\n'
                             % (c[0], c[1] or '—', c[2] or '—', c[3] or '—', c[4] or '—'))
                fh.write('\nالبنود اللي حالتها `not read` أو `not indexed` لسه '
                         'مش مقروءة على الصفحة، ومحدش يبني عليها.\n')
            fh.write('\n## تحذير: `4-2-5` مطبوع مرتين\n\n')
            fh.write('**الرقم `4-2-5-x` لوحده ملتبس. استشهاد في العيلة دي '
                     'من غير صفحته ممنوع.** البلوكين تحت مقروءين على الصفحة، '
                     'وكل واحد بموضوع مختلف.\n\n')
            fh.write('**البلوك الأول — ص.٤-٣٣ → ٤-٤٢**\n\n')
            fh.write('| البند | الصفحة | الموضوع |\n|---|---|---|\n')
            fh.write('| `4-2-5` | ٤-٣٣ | الكوابيل القصيرة |\n')
            fh.write('| `4-2-5-1` | ٤-٣٦ | وصلات الارتكاز المفصلية |\n')
            fh.write('| `4-2-5-2` | ٤-٣٧ | العناصر الخرسانية المركبة المعرضة لعزوم الانحناء |\n')
            fh.write('| `4-2-5-3` | ٤-٣٨ | الشدات والركائز للعناصر الخرسانية القائمة |\n')
            fh.write('| `4-2-5-4` | ٤-٣٨ | المقاومة القصوى لقوى القص الرأسية |\n')
            fh.write('\n**البلوك التاني — ص.٤-٤٨ → ٤-٥٨+**\n\n')
            fh.write('| البند | الصفحة | الموضوع |\n|---|---|---|\n')
            fh.write('| `4-2-5-3` | ٤-٤٨ | جساءة القطاع الخرساني في اللي |\n')
            fh.write('| `4-2-5-2` | ٤-٥٣ | تثبيت صلب تسليح القص |\n')
            fh.write('| `4-2-5-3-2` | ٤-٥٦ | (قبل `4-2-5-4` على نفس الصفحة) |\n')
            fh.write('| `4-2-5-4` | ٤-٥٦ | توقف أسياخ التسليح للعزوم الموجبة |\n')
            fh.write('\n**اتنين `4-2-5-2`، واتنين `4-2-5-3`، واتنين `4-2-5-4`.** '
                     'البلوكين ما يتدمجوش، والحكم على أي استشهاد بيتحدد بصفحته.\n')
            fh.write('\n## العائلات — الرقم لوحده مش عنوان\n\n')
            fh.write('| العيلة | المدى | عدد الصفحات |\n|---|---|---|\n')
            for k in sorted(FAMILY_RANGE):
                r = FAMILY_RANGE[k]
                fh.write('| `%s` | %s | — |\n' % (k, r))
            fh.write('\n`4-2-5-2` مثلاً ممكن يبقى على أي صفحة من ٤-٣٥ لـ٤-٥٥. '
                     'بادج بيوري الرقم من غير صفحة مش بيدل على حاجة في العيلة دي.\n')
            fh.write('\n## ملاحظات مفتوحة\n\n')
            fh.write('**ترتيب الباب الرابع:** `4-2-5` على ص.٤-٣٣ و`4-2-4` على '
                     'ص.٤-٤٩ — الاتنين مقروءين على ١٢٠٠ dpi. الترتيب مش ماشي '
                     'هنا، والأرقام زي المطبوعة. متصلحهاش.\n\n')
            for k, v in MISSING.items():
                fh.write('**`%s`:** %s\n\n' % (k, v))
            for k, v in PARTLY.items():
                fh.write('**`%s`:** %s\n\n' % (k, v))
        print('\nwrote', report)
    return 0


if __name__ == '__main__':
    sys.exit(main())
