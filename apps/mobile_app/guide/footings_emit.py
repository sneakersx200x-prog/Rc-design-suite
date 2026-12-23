# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
import json, pathlib
import importlib.util as _iu
_s=_iu.spec_from_file_location('bidi',HERE + '/bidi.py');_b=_iu.module_from_spec(_s);_s.loader.exec_module(_b)
iso=_b.iso; fold=_b.fold; fix_pages=_b.fix_pages
d = json.load(open(HERE + '/footings-guide.json'))
ST = {"missing":"مش منفّذ","inApp":"منفّذ","assumption":"افتراض","partial":"جزئي"}
def q(x): return "'" + x.replace("\\","\\\\").replace("'","\\'").replace("\n","\\n") + "'"
md = ["# القواعد المنفصلة وهامات الخوازيق — دليل من الكود", "",
      "القواعد: ١٣ خطوة. الهامة: ٧ خطوات. كل رقم بند اتقرأ من صفحته المطبوعة: ص.٦-٦٩ إلى ص.٦-٧٧، وص.٤-٢٦ إلى ص.٤-٢٨.", ""]
for el in d['elements']:
    md += ["## %s" % el['element_ar'], ""]
    for s in el['steps']:
        md.append("### %s. %s" % (s['n'], s['title']))
        if s['cell']: md.append("- **الخانة:** %s" % s['cell'])
        multi = len(s['clauses']) > 1
        for i, (r,p) in enumerate(s['clauses'], 1):
            lab = ('الكود (%d)' % i) if multi else 'الكود'
            md.append("- **%s:** %s — ص.%s" % (lab, r, p))
        md += ["- **الفحص:** %s" % s['check'], "- **الحالة:** %s" % ST[s['status']]]
        if s['note']: md.append("- **ملاحظة:** %s" % s['note'])
        md.append("")
md += ["## فجوات: اللي الكود بيطلبه والتطبيق مالوش فيه", ""]
for g in d['elements'][0]['gaps']:
    md += ["### %s" % g['t'], "- الكود: %s" % g['clause'], "- التطبيق: %s" % g['app'], "- الفرق: %s" % g['why'], ""]
md += ["## أرقام اتحركت — %d" % len(d['elements'][0]['moves']), ""]
for a,b,c in d['elements'][0]['moves']: md.append("- **%s**: %s ← %s" % (a,b,c))
pathlib.Path(HERE + '/footings-guide.md').write_text(fix_pages("\n".join(md)), encoding='utf-8')

dr = ["// GENERATED from footings-guide.json — do not hand-edit.",
      "// Source: ECP 203/2025 printed pages, read in our copy (a 200 ppi scan, no text layer).", "",
      "enum FootingStepStatus { missing, inApp, assumption }", "",
      "class FootingClause { final String ref; final String page; const FootingClause(this.ref, this.page); }", "",
      "class FootingGuideStep {", "  final String key, n, title, check;", "  final String? cell, note;",
      "  final List<FootingClause> clauses;", "  final FootingStepStatus status;",
      "  const FootingGuideStep({required this.key, required this.n, required this.title, required this.check,",
      "    this.cell, this.note, required this.clauses, required this.status});", "}", "",
      "class FootingGap { final String title, clause, app, why; const FootingGap(this.title, this.clause, this.app, this.why); }", "",
      "class FootingMove { final String ref, was, now; const FootingMove(this.ref, this.was, this.now); }", "",
      "class FootingGuideElement {", "  final String key, title;", "  final List<FootingGuideStep> steps;",
      "  const FootingGuideElement(this.key, this.title, this.steps);", "}", ""]
for el in d['elements']:
    name = "footing" if el['element'] == "footings" else "cap"
    dr.append("const List<FootingGuideStep> %sGuideSteps = [" % name)
    for s in el['steps']:
        cl = ", ".join("FootingClause(%s, %s)" % (q(r), q(p)) for r,p in s['clauses'])
        dr.append("  FootingGuideStep(key: %s, n: %s, title: %s, check: %s," % (q(s['key']), q(s['n']), q(s['title']), q(s['check'])))
        dr.append("    cell: %s, status: FootingStepStatus.%s," % (q(s['cell']) if s['cell'] else "null", s['status']))
        dr.append("    clauses: [%s]," % cl)
        dr.append("    note: %s)," % q(s['note']))
    dr += ["];", ""]
dr.append("const List<FootingGap> footingGuideGaps = [")
for g in d['elements'][0]['gaps']:
    dr.append("  FootingGap(%s, %s, %s, %s)," % tuple(q(x) for x in (g['t'], g['clause'], g['app'], g['why'])))
dr += ["];", "", "const List<FootingMove> footingGuideMoves = ["]
for a,b,c in d['elements'][0]['moves']:
    dr.append("  FootingMove(%s, %s, %s)," % tuple(q(x) for x in (a,b,c)))
dr += ["];", "", "const List<FootingGuideElement> footingGuideElements = [",
       "  FootingGuideElement('footings', 'القواعد المنفصلة', footingGuideSteps),",
       "  FootingGuideElement('caps', 'هامات الخوازيق', capGuideSteps),", "];"]
(pathlib.Path(BUILD) / 'footing_guide.dart').write_text(fix_pages("\n".join(dr)), encoding='utf-8')
print("md+dart ok")
