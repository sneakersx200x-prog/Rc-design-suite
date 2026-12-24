#!/usr/bin/env python3
"""printedOf(logical) — يحوّل رقم بند منطقي للشكل المطبوع في فهرس/متن ٢٠١.

⚠️ الأداة بتتحقق من **الشكل**، مش من **المعنى**. رقم ممكن يطابق الشكل
ويشاور على بند تاني — فالعنوان المطبوع يفضل هو الحكم الأخير.

⚠️ حالة الحروف (أ/ب/a/b) **مش متحققة**: الـ٧٣ صف اللي أكدت القاعدة كلهم
أرقام. الحالة الوحيدة بحرف عندي (جدول ٨-٢-أ) الحرف فيها في آخر الرقم،
يعني **مش ماشية على قاعدة العكس**. فلو الرقم فيه حرف: اتحقق من العنوان،
ومتعتمدش على الدالة.

القاعدة المؤكدة بالبيانات: المطبوع = عكس ترتيب مجموعات الرقم المنطقي.
    8-7-3-2-1  ->  1-2-3-7-8
    8-4-1      ->  1-4-8
    8-5        ->  5-8

التحقق: 73 صف من فهرس الباب الثامن في SEISMIC-201.md — 72 طابقوا، وواحد
(8-7-3-4) اتعلّم كصف محتاج تأكيد من ترويسة المتن.

الاستخدام:
    python3 printed_of.py 8-7-3-2-1      # -> 1-2-3-7-8
    python3 printed_of.py --check        # يشغّل التحقق على ملف الدليل
"""
import re
import sys
import pathlib

AR = '٠١٢٣٤٥٦٧٨٩'


def to_ascii(s: str) -> str:
    return s.translate(str.maketrans(AR, '0123456789'))


def printed_of(logical: str) -> str:
    """الشكل المطبوع المتوقع لرقم بند منطقي."""
    return '-'.join(reversed(str(logical).strip().split('-')))


def check(md_path: pathlib.Path):
    t = md_path.read_text(encoding='utf-8')
    rows = re.findall(
        r'\|\s*([٠-٩]+(?:-[٠-٩]+)*)\s*\|\s*\*\*([0-9]+(?:-[0-9]+)*)\*\*\s*\|', t)
    ok, bad = 0, []
    for pr, lo in rows:
        got, exp = to_ascii(pr), printed_of(lo)
        if got == exp:
            ok += 1
        else:
            bad.append((lo, got, exp))
    print(f'rows={len(rows)} match={ok} mismatch={len(bad)}')
    for lo, got, exp in bad:
        print(f'  logical {lo}: printed={got} predicted={exp}')
    return bad


if __name__ == '__main__':
    if len(sys.argv) == 1:
        print(__doc__)
    elif sys.argv[1] == '--check':
        md = pathlib.Path(__file__).resolve().parent.parent / 'SEISMIC-201.md'
        check(md)
    else:
        print(printed_of(sys.argv[1]))
