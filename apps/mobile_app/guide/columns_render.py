# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
import json, pathlib, re
import importlib.util as _iu
_s=_iu.spec_from_file_location('bidi',HERE + '/bidi.py');_b=_iu.module_from_spec(_s);_s.loader.exec_module(_b)
iso=_b.iso; fold=_b.fold; fix_pages=_b.fix_pages
d = json.load(open(HERE + '/columns-guide.json'))
S, G, M = d['steps'], d['gaps'], d['moves']
ST = {"missing":"مش منفّذ","sheetOnly":"في الشيت بس","inApp":"منفّذ","assumption":"افتراض","notRead":"لسه مقروءش"}
out = pathlib.Path(BUILD)
def q(x): return "'" + x.replace("\\","\\\\").replace("'","\\'").replace("\n","\\n") + "'"

# ---- markdown
md = ["# الأعمدة — دليل من الكود", "",
      "١٥ خطوة. كل رقم بند اتقرأ من عنوانه المطبوع في النسخة اللي معانا (سكان ٢٠٠ ppi). الحالة بتقول التطبيق بيعمل إيه دلوقتي.", ""]
for s in S:
    md.append("## %s. %s" % (s['n'], s['title']))
    if s['cell']: md.append("- **الخانة:** %s" % s['cell'])
    for r,p in s['clauses']: md.append("- **الكود:** %s — ص.%s" % (r,p))
    md.append("- **الفحص:** %s" % s['check'])
    md.append("- **الحالة:** %s" % ST[s['status']])
    if s['note']: md.append("- **ملاحظة:** %s" % s['note'])
    md.append("")
md += ["## فحوص الكود اللي التطبيق مابيعملهاش", ""]
for g in G: md += ["### %s" % g['t'], "- الكود: %s" % g['clause'], "- التطبيق: %s" % g['app'], "- الفرق: %s" % g['why'], ""]
md += ["## أرقام اتحركت — %d" % len(M), ""]
for a,b,c in M: md.append("- **%s**: %s ← %s" % (a,b,c))
(out/'columns-guide.md').write_text(fix_pages("\n".join(md)), encoding='utf-8')

# ---- dart
dr = ["// GENERATED from columns-guide.json — do not hand-edit.",
      "// Source: ECP 203/2025 printed headings, read in our copy (a 200 ppi scan, no text layer).", "",
      "enum ColumnStepStatus { missing, sheetOnly, inApp, assumption, notRead }", "",
      "class ColumnClause { final String ref; final String page; const ColumnClause(this.ref, this.page); }", "",
      "class ColumnGuideStep {", "  final String key, n, title, check;", "  final String? cell, note;",
      "  final List<ColumnClause> clauses;", "  final ColumnStepStatus status;",
      "  const ColumnGuideStep({required this.key, required this.n, required this.title, required this.check,",
      "    this.cell, this.note, required this.clauses, required this.status});", "}", "",
      "class ColumnGap { final String title, clause, app, why; const ColumnGap(this.title, this.clause, this.app, this.why); }", "",
      "class ColumnMove { final String ref, was, now; const ColumnMove(this.ref, this.was, this.now); }", "",
      "const List<ColumnGuideStep> columnGuideSteps = ["]
for s in S:
    cl = ", ".join("ColumnClause(%s, %s)" % (q(r), q(p)) for r,p in s['clauses'])
    dr.append("  ColumnGuideStep(key: %s, n: %s, title: %s, check: %s," % (q(s['key']), q(s['n']), q(s['title']), q(s['check'])))
    dr.append("    cell: %s, note: %s," % (q(s['cell']) if s['cell'] else 'null', q(s['note']) if s['note'] else 'null'))
    dr.append("    clauses: [%s], status: ColumnStepStatus.%s)," % (cl, s['status']))
dr += ["];", "", "const List<ColumnGap> columnGuideGaps = ["]
for g in G: dr.append("  ColumnGap(%s, %s, %s, %s)," % (q(g['t']), q(g['clause']), q(g['app']), q(g['why'])))
dr += ["];", "", "const List<ColumnMove> columnGuideMoves = ["]
for a,b,c in M: dr.append("  ColumnMove(%s, %s, %s)," % (q(a), q(b), q(c)))
dr += ["];", ""]
(out/'column_guide.dart').write_text(fix_pages("\n".join(dr)), encoding='utf-8')
print("md+dart ok")
