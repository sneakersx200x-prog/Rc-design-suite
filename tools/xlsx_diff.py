#!/usr/bin/env python3
"""Cell-by-cell diff between two workbook builds.

Used to find out which numbers moved between the source build a module was
calibrated against and the current head. Prints one line per changed cell with
the row label, so a moved design value can be traced to the check it belongs to
instead of being noticed mid-argument.

Usage:
  python3 tools/xlsx_diff.py OLD.xlsx NEW.xlsx            # every sheet
  python3 tools/xlsx_diff.py OLD.xlsx NEW.xlsx 'Slabs'    # one sheet
  python3 tools/xlsx_diff.py OLD.xlsx NEW.xlsx --tol 1e-9

Values compare as floats when both sides parse as numbers, otherwise as text.
Formulas are reported separately: a cell whose formula changed is listed even
when its value did not, because a changed formula is a changed rule.
"""
import io
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
RNS = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}'


class Workbook:
    def __init__(self, path):
        self.path = path
        self.z = zipfile.ZipFile(path)
        wb = ET.fromstring(self.z.read('xl/workbook.xml'))
        relmap = dict(re.findall(r'Id="([^"]+)"[^>]*Target="([^"]+)"',
                                 self.z.read('xl/_rels/workbook.xml.rels').decode()))
        self.parts = {}
        for s in wb.iter(NS + 'sheet'):
            t = relmap[s.get(RNS + 'id')]
            self.parts[s.get('name')] = t if t.startswith('xl/') else 'xl/' + t.lstrip('/')
        self.sst = []
        if 'xl/sharedStrings.xml' in self.z.namelist():
            for si in ET.fromstring(self.z.read('xl/sharedStrings.xml')).iter(NS + 'si'):
                self.sst.append(''.join(t.text or '' for t in si.iter(NS + 't')))

    def sheet(self, name):
        cells = {}
        for _, el in ET.iterparse(io.BytesIO(self.z.read(self.parts[name])), events=('end',)):
            if el.tag != NS + 'c':
                continue
            f = el.find(NS + 'f')
            v = el.find(NS + 'v')
            isel = el.find(NS + 'is')
            inline = None
            if isel is not None:
                inline = ''.join(x.text or '' for x in isel.iter(NS + 't'))
            t = el.get('t')
            vv = v.text if v is not None else None
            if t == 's' and vv is not None:
                try:
                    disp = self.sst[int(vv)]
                except (IndexError, ValueError):
                    disp = vv
            elif t == 'inlineStr':
                disp = inline
            else:
                disp = vv
            cells[el.get('r')] = {'v': disp, 'f': (f.text if f is not None else None)}
        return cells


def as_num(text):
    if text is None:
        return None
    try:
        return float(text)
    except (TypeError, ValueError):
        return None


def label_for(cells, ref):
    row = re.match(r'([A-Z]+)(\d+)', ref).group(2)
    for col in ('B', 'A', 'C'):
        c = cells.get(f'{col}{row}')
        if c and c['v']:
            text = str(c['v']).strip()
            if text:
                return text[:70]
    return ''


def diff_sheet(old_cells, new_cells, tol):
    moved, reworded = [], []
    for ref in sorted(set(old_cells) | set(new_cells), key=lambda r: (
            int(re.match(r'[A-Z]+(\d+)', r).group(1)), re.match(r'([A-Z]+)', r).group(1))):
        o = old_cells.get(ref, {}).get('v')
        n = new_cells.get(ref, {}).get('v')
        of = old_cells.get(ref, {}).get('f')
        nf = new_cells.get(ref, {}).get('f')
        on, nn = as_num(o), as_num(n)
        if on is not None and nn is not None:
            if abs(on - nn) > tol:
                moved.append((ref, o, n))
        elif (o or '') != (n or ''):
            moved.append((ref, o, n))
        if (of or '') != (nf or ''):
            reworded.append((ref, of, nf))
    return moved, reworded


def main(argv):
    args = [a for a in argv[1:] if not a.startswith('--')]
    tol = 1e-9
    for a in argv[1:]:
        if a.startswith('--tol'):
            tol = float(a.split('=', 1)[1])
    if len(args) < 2:
        print(__doc__)
        return 2
    old, new = Workbook(args[0]), Workbook(args[1])
    only = args[2] if len(args) > 2 else None
    sheets = [only] if only else [s for s in old.parts if s in new.parts]
    total = 0
    for name in sheets:
        if name not in old.parts or name not in new.parts:
            print(f'== {name}: sheet missing on one side')
            continue
        oc, nc = old.sheet(name), new.sheet(name)
        moved, reworded = diff_sheet(oc, nc, tol)
        if not moved and not reworded:
            continue
        print(f'\n== {name}: {len(moved)} value change(s), {len(reworded)} formula change(s)')
        for ref, o, n in moved:
            total += 1
            print(f'  {ref:>8}  {label_for(nc, ref):<70}  {o!s:>24}  ->  {n}')
        for ref, o, n in reworded:
            print(f'  {ref:>8}  FORMULA  {(o or "")[:90]}  ->  {(n or "")[:90]}')
    print(f'\ntotal value changes: {total}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
