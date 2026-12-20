#!/usr/bin/env python3
"""Compile a workbook sheet into a formula graph, and evaluate it.

This is the reference implementation of the engine's front half: it reads the
workbook, extracts every cell's formula and cached value, and evaluates the
formulas itself. The evaluator is the point: if it reproduces the workbook's own
cached values cell for cell, the same graph can be shipped to the app and
executed there, and the comparison is the gate.

Usage:
  python3 tools/graph_compile.py WORKBOOK.xlsx 'Sheet Name' [--limit N]
  python3 tools/graph_compile.py WORKBOOK.xlsx 'Sheet Name' --dump out.json

Exit code is 0 when every formula cell matches its cached value, 1 otherwise,
so it can be a CI gate.
"""
import io
import json
import math
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
RNS = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}'


# --------------------------------------------------------------------------
# workbook reader
# --------------------------------------------------------------------------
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
        self.names = {}
        for dn in wb.iter(NS + 'definedName'):
            self.names[dn.get('name')] = dn.text or ''
        self._cache = {}

    def sheet(self, name):
        if name in self._cache:
            return self._cache[name]
        cells = {}
        for _, el in ET.iterparse(io.BytesIO(self.z.read(self.parts[name])), events=('end',)):
            if el.tag != NS + 'c':
                continue
            f = el.find(NS + 'f')
            v = el.find(NS + 'v')
            isel = el.find(NS + 'is')
            inline = ''.join(x.text or '' for x in isel.iter(NS + 't')) if isel is not None else None
            t = el.get('t')
            vv = v.text if v is not None else None
            if t == 's' and vv is not None:
                try:
                    val = self.sst[int(vv)]
                except (ValueError, IndexError):
                    val = vv
            elif t == 'inlineStr':
                val = inline
            elif t == 'b':
                val = (vv == '1')
            elif t == 'e':
                val = '#ERR'
            else:
                val = vv
            cells[el.get('r')] = {'f': f.text if f is not None else None, 'v': val}
        self._cache[name] = cells
        return cells


# --------------------------------------------------------------------------
# tokenizer and parser
# --------------------------------------------------------------------------
TOKEN = re.compile(r"""
    (?P<ws>\s+)
  | (?P<string>"(?:[^"]|"")*")
  | (?P<ref>(?:'(?:[^']|'')+'|[A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)!)?\$?[A-Z]{1,3}\$?\d+(?::\$?[A-Z]{1,3}\$?\d+)?
  | (?P<name>[A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)
  | (?P<num>\d+(?:\.\d*)?(?:[eE][+-]?\d+)?|\.\d+)
  | (?P<op><=|>=|<>|[-+*/^&=<>%(),;:])
""", re.X)


def tokenize(text):
    pos, out = 0, []
    while pos < len(text):
        m = TOKEN.match(text, pos)
        if not m:
            raise SyntaxError(f'cannot tokenize at {text[pos:pos+20]!r}')
        pos = m.end()
        kind = m.lastgroup
        if kind == 'ws':
            continue
        out.append((kind, m.group()))
    return out


class Parser:
    """Pratt parser for the Excel expression subset the workbook uses."""

    def __init__(self, tokens):
        self.t = tokens
        self.i = 0

    def peek(self):
        return self.t[self.i] if self.i < len(self.t) else (None, None)

    def next(self):
        tok = self.peek()
        self.i += 1
        return tok

    def parse(self):
        node = self.expr(0)
        if self.i != len(self.t):
            raise SyntaxError(f'trailing tokens {self.t[self.i:]}')
        return node

    BP = {'=': 1, '<>': 1, '<': 1, '>': 1, '<=': 1, '>=': 1,
          '&': 2, '+': 3, '-': 3, '*': 4, '/': 4, '^': 5}

    def expr(self, min_bp):
        kind, val = self.next()
        if kind == 'op' and val == '-':
            left = ('neg', self.expr(6))
        elif kind == 'op' and val == '+':
            left = self.expr(6)
        elif kind == 'num':
            left = ('num', float(val))
        elif kind == 'string':
            left = ('str', val[1:-1].replace('""', '"'))
        elif kind == 'ref':
            left = ('ref', val)
        elif kind == 'name':
            if self.peek()[1] == '(':
                self.next()
                args = []
                if self.peek()[1] != ')':
                    while True:
                        args.append(self.expr(0))
                        if self.peek()[1] == ',':
                            self.next()
                            continue
                        break
                if self.peek()[1] != ')':
                    raise SyntaxError('expected )')
                self.next()
                left = ('call', val.upper(), args)
            else:
                left = ('name', val.upper())
        elif kind == 'op' and val == '(':
            left = self.expr(0)
            if self.next()[1] != ')':
                raise SyntaxError('expected )')
        else:
            raise SyntaxError(f'unexpected {kind} {val!r}')
        while True:
            kind, val = self.peek()
            if kind != 'op' or val not in self.BP:
                break
            bp = self.BP[val]
            if bp < min_bp:
                break
            self.next()
            right = self.expr(bp + 1)
            left = ('bin', val, left, right)
        return left


_parsed = {}


def parse_formula(text):
    if text in _parsed:
        return _parsed[text]
    if text.startswith('='):
        text = text[1:]
    node = Parser(tokenize(text)).parse()
    _parsed[text] = node
    return node


# --------------------------------------------------------------------------
# evaluator
# --------------------------------------------------------------------------
class Err(Exception):
    pass


REF = re.compile(r"^(?:(?P<sheet>'(?:[^']|'')+'|[^!]+)!)?(?P<a>\$?[A-Z]{1,3}\$?\d+)(?::(?P<b>\$?[A-Z]{1,3}\$?\d+))?$")


def split_ref(ref):
    m = REF.match(ref)
    if not m:
        raise Err(f'bad ref {ref}')
    sheet = m.group('sheet')
    if sheet:
        sheet = sheet.strip("'").replace("''", "'")
    return sheet, m.group('a').replace('$', ''), (m.group('b') or '').replace('$', '')


def col_row(ref):
    m = re.match(r'([A-Z]+)(\d+)', ref)
    col = 0
    for ch in m.group(1):
        col = col * 26 + (ord(ch) - 64)
    return col, int(m.group(2))


def col_name(n):
    s = ''
    while n:
        n, r = divmod(n - 1, 26)
        s = chr(65 + r) + s
    return s


class Evaluator:
    def __init__(self, wb, sheet):
        self.wb = wb
        self.sheet = sheet
        self.memo = {}
        self.visiting = set()

    def cell(self, sheet, ref):
        key = (sheet or self.sheet, ref)
        if key in self.memo:
            return self.memo[key]
        if key in self.visiting:
            raise Err(f'circular {key}')
        self.visiting.add(key)
        cells = self.wb.sheet(key[0])
        c = cells.get(ref)
        if c is None:
            val = None
        elif c['f']:
            val = self.eval(parse_formula(c['f']), key[0])
        else:
            val = coerce(c['v'])
        self.visiting.discard(key)
        self.memo[key] = val
        return val

    def range_values(self, sheet, a, b):
        c1, r1 = col_row(a)
        c2, r2 = col_row(b)
        out = []
        for r in range(min(r1, r2), max(r1, r2) + 1):
            for c in range(min(c1, c2), max(c1, c2) + 1):
                out.append(self.cell(sheet, f'{col_name(c)}{r}'))
        return out

    def eval(self, node, sheet):
        kind = node[0]
        if kind == 'num':
            return node[1]
        if kind == 'str':
            return node[1]
        if kind == 'neg':
            v = self.eval(node[1], sheet)
            return -num(v)
        if kind == 'ref':
            s, a, b = split_ref(node[1])
            if b:
                return ('range', s or sheet, a, b)
            return self.cell(s or sheet, a)
        if kind == 'name':
            name = node[1]
            if name == 'TRUE':
                return True
            if name == 'FALSE':
                return False
            target = self.wb.names.get(name)
            if target:
                s, a, b = split_ref(target)
                if b:
                    return ('range', s or sheet, a, b)
                return self.cell(s or sheet, a)
            raise Err(f'unknown name {name}')
        if kind == 'bin':
            op = node[1]
            l = self.eval(node[2], sheet)
            r = self.eval(node[3], sheet)
            if op == '&':
                return text(l) + text(r)
            if op in ('=', '<>', '<', '>', '<=', '>='):
                a, b = cmp_vals(l, r)
                return {'=': a == b, '<>': a != b, '<': a < b, '>': a > b,
                        '<=': a <= b, '>=': a >= b}[op]
            a, b = num(l), num(r)
            if op == '+':
                return a + b
            if op == '-':
                return a - b
            if op == '*':
                return a * b
            if op == '/':
                if b == 0:
                    raise Err('div0')
                return a / b
            if op == '^':
                return a ** b
        if kind == 'call':
            return self.call(node[1], node[2], sheet)
        raise Err(f'bad node {kind}')

    def call(self, fn, arg_nodes, sheet):
        def val(i):
            return self.eval(arg_nodes[i], sheet)

        def flat(i):
            v = val(i)
            if isinstance(v, tuple) and v[0] == 'range':
                return [x for x in self.range_values(v[1], v[2], v[3]) if x is not None]
            return [v]

        def nums(i):
            out = []
            for x in flat(i):
                if isinstance(x, bool):
                    out.append(1.0 if x else 0.0)
                elif isinstance(x, (int, float)):
                    out.append(float(x))
                elif isinstance(x, str):
                    try:
                        out.append(float(x))
                    except ValueError:
                        pass
            return out

        if fn == 'IF':
            cond = val(0)
            return val(1) if truthy(cond) else (val(2) if len(arg_nodes) > 2 else False)
        if fn == 'IFERROR':
            try:
                v = val(0)
                if isinstance(v, str) and v.startswith('#'):
                    return val(1)
                return v
            except Err:
                return val(1)
        if fn == 'AND':
            return all(truthy(x) for i in range(len(arg_nodes)) for x in flat(i))
        if fn == 'OR':
            return any(truthy(x) for i in range(len(arg_nodes)) for x in flat(i))
        if fn == 'NOT':
            return not truthy(val(0))
        if fn == 'MAX':
            vs = [x for i in range(len(arg_nodes)) for x in nums(i)]
            return max(vs) if vs else 0.0
        if fn == 'MIN':
            vs = [x for i in range(len(arg_nodes)) for x in nums(i)]
            return min(vs) if vs else 0.0
        if fn == 'SUM':
            return sum(x for i in range(len(arg_nodes)) for x in nums(i))
        if fn == 'SUMPRODUCT':
            cols = [nums(i) for i in range(len(arg_nodes))]
            n = min(len(c) for c in cols)
            return sum(math.prod(c[k] for c in cols) for k in range(n))
        if fn == 'AVERAGE':
            vs = [x for i in range(len(arg_nodes)) for x in nums(i)]
            return sum(vs) / len(vs) if vs else 0.0
        if fn == 'MEDIAN':
            vs = sorted(x for i in range(len(arg_nodes)) for x in nums(i))
            if not vs:
                return 0.0
            m = len(vs) // 2
            return vs[m] if len(vs) % 2 else (vs[m - 1] + vs[m]) / 2
        if fn == 'ABS':
            return abs(num(val(0)))
        if fn == 'SQRT':
            v = num(val(0))
            if v < 0:
                raise Err('sqrt')
            return math.sqrt(v)
        if fn == 'PI':
            return math.pi
        if fn == 'ROUND':
            d = int(num(val(1))) if len(arg_nodes) > 1 else 0
            return round(num(val(0)), d)
        if fn == 'ROUNDUP':
            d = int(num(val(1))) if len(arg_nodes) > 1 else 0
            f = 10 ** d
            v = num(val(0))
            return math.ceil(v * f - 1e-9) / f
        if fn == 'ROUNDDOWN':
            d = int(num(val(1))) if len(arg_nodes) > 1 else 0
            f = 10 ** d
            return math.floor(num(val(0)) * f + 1e-9) / f
        if fn == 'INT':
            return math.floor(num(val(0)))
        if fn == 'MOD':
            a, b = num(val(0)), num(val(1))
            return a - b * math.floor(a / b)
        if fn == 'SIN':
            return math.sin(num(val(0)))
        if fn == 'COS':
            return math.cos(num(val(0)))
        if fn == 'ATAN2':
            return math.atan2(num(val(0)), num(val(1)))
        if fn == 'ISNUMBER':
            v = val(0)
            return isinstance(v, (int, float)) and not isinstance(v, bool)
        if fn == 'ISTEXT':
            return isinstance(val(0), str)
        if fn == 'ISERROR':
            try:
                v = val(0)
                return isinstance(v, str) and v.startswith('#')
            except Err:
                return True
        if fn == 'NA':
            return '#N/A'
        if fn == 'LEFT':
            s = text(val(0))
            n = int(num(val(1))) if len(arg_nodes) > 1 else 1
            return s[:n]
        if fn == 'LEN':
            return float(len(text(val(0))))
        if fn == 'TEXT':
            v = num(val(0))
            fmt = text(val(1))
            dec = fmt.count('0', fmt.find('.') + 1) if '.' in fmt else 0
            return f'{v:,.{dec}f}' if ',' in fmt else f'{v:.{dec}f}'
        if fn == 'CHOOSE':
            k = int(num(val(0)))
            if k < 1 or k >= len(arg_nodes):
                raise Err('choose')
            return val(k)
        if fn == 'INDEX':
            rng = val(0)
            if not (isinstance(rng, tuple) and rng[0] == 'range'):
                raise Err('index on non-range')
            s, a, b = rng[1], rng[2], rng[3]
            c1, r1 = col_row(a)
            c2, r2 = col_row(b)
            rows = max(r1, r2) - min(r1, r2) + 1
            cols = max(c1, c2) - min(c1, c2) + 1
            ri = int(num(val(1))) if len(arg_nodes) > 1 else 1
            ci = int(num(val(2))) if len(arg_nodes) > 2 else 1
            if cols == 1 and len(arg_nodes) == 2:
                ci, ri = 1, ri
            if not (1 <= ri <= rows and 1 <= ci <= cols):
                raise Err('index out of range')
            return self.cell(s, f'{col_name(min(c1,c2)+ci-1)}{min(r1,r2)+ri-1}')
        if fn == 'MATCH':
            target = val(0)
            rng = val(1)
            if not (isinstance(rng, tuple) and rng[0] == 'range'):
                raise Err('match on non-range')
            vals = self.range_values(rng[1], rng[2], rng[3])
            for k, v in enumerate(vals, start=1):
                if cmp_vals(v, target)[0] == cmp_vals(v, target)[1]:
                    return float(k)
            raise Err('#N/A')
        if fn == 'LOOKUP':
            target = num(val(0))
            arr = nums(1)
            res = nums(2) if len(arg_nodes) > 2 else arr
            best = None
            for k, v in enumerate(arr):
                if v <= target + 1e-12:
                    best = k
            if best is None:
                raise Err('#N/A')
            return res[best]
        if fn == 'COUNTIF':
            rng = val(0)
            crit = text(val(1))
            vals = self.range_values(rng[1], rng[2], rng[3])
            return float(sum(1 for v in vals if matches(v, crit)))
        if fn == 'COUNT':
            return float(len(nums(0)))
        if fn == 'ROW':
            return 0.0
        raise Err(f'unhandled function {fn}')


def matches(v, crit):
    crit = crit.strip()
    if crit.startswith('"') and crit.endswith('"'):
        crit = crit[1:-1]
    if crit.startswith('*') and crit.endswith('*'):
        return text(v).lower().find(crit.strip('*').lower()) >= 0
    if crit.startswith('*'):
        return text(v).lower().endswith(crit[1:].lower())
    if crit.endswith('*'):
        return text(v).lower().startswith(crit[:-1].lower())
    return text(v) == crit


def coerce(v):
    if v is None:
        return None
    if isinstance(v, bool):
        return v
    try:
        return float(v)
    except (TypeError, ValueError):
        return v


def num(v):
    if isinstance(v, tuple) and v[0] == 'range':
        raise Err('range used as scalar')
    if isinstance(v, bool):
        return 1.0 if v else 0.0
    if isinstance(v, (int, float)):
        return float(v)
    if v is None:
        return 0.0
    if isinstance(v, str):
        if v.startswith('#'):
            raise Err(v)
        try:
            return float(v)
        except ValueError:
            raise Err(f'not a number: {v!r}')
    raise Err(f'not a number: {v!r}')


def text(v):
    if v is None:
        return ''
    if isinstance(v, bool):
        return 'TRUE' if v else 'FALSE'
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v)


def truthy(v):
    if isinstance(v, bool):
        return v
    if isinstance(v, (int, float)):
        return v != 0
    if v is None:
        return False
    if isinstance(v, str):
        return v.upper() == 'TRUE'
    return False


def cmp_vals(a, b):
    a2, b2 = coerce(a), coerce(b)
    if isinstance(a2, str) or isinstance(b2, str):
        return text(a), text(b)
    return num(a2), num(b2)


def close(a, b, tol=1e-9):
    try:
        fa, fb = float(a), float(b)
    except (TypeError, ValueError):
        return text(a).strip() == text(b).strip()
    return abs(fa - fb) <= tol * max(1.0, abs(fa), abs(fb))


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    path, sheet = argv[1], argv[2]
    wb = Workbook(path)
    cells = wb.sheet(sheet)
    ev = Evaluator(wb, sheet)
    total = match = errs = 0
    failures = []
    for ref, c in sorted(cells.items(), key=lambda kv: (col_row(kv[0])[1], col_row(kv[0])[0])):
        if not c['f']:
            continue
        total += 1
        cached = coerce(c['v'])
        try:
            got = ev.cell(sheet, ref)
        except (Err, SyntaxError, RecursionError) as e:
            errs += 1
            failures.append((ref, c['f'][:70], str(e), cached))
            continue
        if close(got, cached):
            match += 1
        else:
            failures.append((ref, c['f'][:70], got, cached))
    pct = (100.0 * match / total) if total else 100.0
    print(f'sheet: {sheet}')
    print(f'formula cells: {total}  matched: {match}  errors: {errs}  match: {pct:.2f}%')
    for ref, f, got, cached in failures[:15]:
        print(f'  {ref:8s} {f}\n           got={got!r} cached={cached!r}')
    if len(failures) > 15:
        print(f'  ... {len(failures) - 15} more')
    return 0 if match == total else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
