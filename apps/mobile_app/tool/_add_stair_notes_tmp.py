p = 'lib/l10n.dart'
s = open(p).read()


def lit(x):
    return "'" + x.replace("'", "\\'") + "'"


entries = [
    ("6-2-1-3 item 4", "6-2-1-3 بند 4"),
    ("6-2-1-3 item 7", "6-2-1-3 بند 7"),
    ("6-2-1-3 item 5, placed at the top face", "6-2-1-3 بند 5، عند الوش العلوي"),
    ("6-2-1-1-1 to 6-2-1-3", "6-2-1-1-1 إلى 6-2-1-3"),
    ("6-2-1-1-1 to 6-2-1-3, on the cantilever moment", "6-2-1-1-1 إلى 6-2-1-3، على عزم الكابولي"),
    ("one-way slab design on the landing span, 6-2-1-1-1 to 6-2-1-3", "تصميم بلاطة اتجاه واحد على بحر البسطة، 6-2-1-1-1 إلى 6-2-1-3"),
    ("Eq 4-66 (4-50); the bend factor 0.75 is table 4-7", "معادلة 4-66 (4-50)؛ معامل الانحناء 0.75 من جدول 4-7"),
    ("a fifth of the main steel and four bars a metre, 6-2-1-3 item 7", "خُمس الحديد الأساسي وأربع أسياخ في المتر، 6-2-1-3 بند 7"),
    ("minimum steel, 6-2-1-3 item 6: the section needs it even where the moment does not", "الحد الأدنى للحديد، 6-2-1-3 بند 6: القطاع محتاجه حتى لو العزم مش محتاجه"),
    ("practice — no clause: a bar at the nosing to hold the arris", "عارف — مفيش بند: سيخ عند النائمة يمسك الحرف"),
    ("engineering judgement: the landing edge is a support, so the moment there is negative", "تقدير هندسي: طرف البسطة ركيزة، فالعزم هناك سالب"),
    ("reference p.27, S2 Cantilever: practice, not a code clause", "مرجع ص.27، S2 كابولي: عارف، مش بند كود"),
    ("the beam engine: designBeam, ECP 203 ch.4", "محرك الكمرات: designBeam، الكود المصري 203 باب 4"),
    ("the geometry of a saw-tooth soffit", "هندسة سقف مسنن"),
    ("2 phi 10 per step, reference p.187 (practice)", "سيخان 10 لكل درجة، مرجع ص.187 (عارف)"),
    ("5 phi 8 per metre, reference p.184 (practice); the greater of it and 0.0015 b t, 6-2-1-2-3", "5 أسياخ 8 في المتر، مرجع ص.184 (عارف)؛ الأكبر منه ومن 0.0015 b t، 6-2-1-2-3"),
    ("0.0015 b t, 6-2-1-2-3; 5 phi 8/m is the reference's practice", "0.0015 b t، 6-2-1-2-3؛ و5 أسياخ 8/م هي عارف المرجع"),
    ("no drop is entered: the first flight starts at floor level. If it starts below, enter the depth and this row checks the vertical anchorage into it.", "مفيش هبوط مدخل: أول قلبة بتبدأ عند منسوب الأرضية. لو بتبدأ تحته، ادخل العمق والسطر ده يفحص التماسك الرأسي جواه."),
    ("As/3 at the top face: engineering judgement for partial restraint, not a clause; L/4 each side, practice", "As/3 عند الوش العلوي: تقدير هندسي لتقييد جزئي، مش بند؛ L/4 على كل جانب، عارف"),
    ("As/3 at the top over the flight edge: engineering judgement for partial restraint, not a clause", "As/3 عند الوش العلوي على طرف القلبة: تقدير هندسي لتقييد جزئي، مش بند"),
]

add = ''
n = 0
for k, v in entries:
    if lit(k) in s:
        continue
    add += "  %s: %s,\n" % (lit(k), lit(v))
    n += 1
anchor = "  'ORTHO': 'قائم',\n"
assert s.count(anchor) == 1
open(p, 'w').write(s.replace(anchor, anchor + add))
print('added', n)
