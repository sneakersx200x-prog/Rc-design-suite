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
import os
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
            elif t == 'str':
                val = vv  # a formula's text result stays text
            else:
                # No type attribute means a number. The type has to survive the
                # read: text that happens to look like a number ("5") is text,
                # and Excel compares it as text.
                try:
                    val = float(vv) if vv is not None else None
                except (TypeError, ValueError):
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
  | (?P<ref>(?:(?:'(?:[^']|'')+'|[A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)!)?\$?[A-Z]{1,3}\$?\d+(?::\$?[A-Z]{1,3}\$?\d+)?)
  | (?P<name>[A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)
  | (?P<num>\d+(?:\.\d*)?(?:[eE][+-]?\d+)?|\.\d+)
  | (?P<op><=|>=|<>|[-+*/^&=<>%(),;:{}])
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
          '&': 2, '+': 3, '-': 3, '*': 4, '/': 4, '^': 5, ':': 6}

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
        elif kind == 'op' and val == '{':
            rows = [[]]
            if self.peek()[1] != '}':
                while True:
                    rows[-1].append(self.expr(0))
                    t = self.peek()[1]
                    if t == ',':
                        self.next()
                        continue
                    if t == ';':
                        self.next()
                        rows.append([])
                        continue
                    break
            if self.next()[1] != '}':
                raise SyntaxError('expected }')
            left = ('array', rows)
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


def as_list(v):
    if isinstance(v, tuple) and v[0] == 'range':
        raise Err('range in a context that needs one value')
    if isinstance(v, tuple) and v[0] == 'arr':
        return [x for row in v[1] for x in row]
    return None


def bin_scalar(op, l, r):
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
    raise Err(f'bad operator {op}')


class Evaluator:
    def __init__(self, wb, sheet):
        self.wb = wb
        self.sheet = sheet
        self.memo = {}
        self.visiting = set()
        # Excel resolves a range used where one value is expected by taking the
        # cell in the formula's own row or column (implicit intersection), but
        # inside SUMPRODUCT the same range stays an array.
        self.array_ctx = 0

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
            prev = getattr(self, 'cur', None)
            self.cur = (key[0], ref)
            try:
                val = self.eval(parse_formula(c['f']), key[0])
                # Excel shows a formula that resolves to an empty cell as 0.
                # Empty cells stay empty inside comparisons, which is why the
                # conversion happens here and not in eval().
                if val is None:
                    val = 0.0
                # An array left in a single cell is #VALUE! in Excel, which is
                # what INDEX(range,0,n) produces there.
                if isinstance(val, tuple) and val[0] == 'arr':
                    val = '#VALUE!'
            finally:
                self.cur = prev
                # A cell that raises must not stay marked as in progress, or
                # every later reader of it reports a false circular reference.
                self.visiting.discard(key)
        else:
            val = coerce(c['v'])
        self.visiting.discard(key)
        self.memo[key] = val
        return val

    def addr(self, node, sheet):
        """Resolve a node to a cell address, for a range whose end is computed."""
        if node[0] == 'name':
            target = self.wb.names.get(node[1])
            if not target:
                lower = getattr(self.wb, 'names_lc', None) or {}
                target = lower.get(node[1].lower())
            if not target:
                raise Err(f'unknown name {node[1]}')
            return self.addr(parse_formula(target.lstrip('=')), sheet)
        if node[0] == 'ref':
            s, a, b = split_ref(node[1])
            if b:
                raise Err('a range used where a cell address is needed')
            return s or sheet, a
        if node[0] == 'call' and node[1] == 'INDEX':
            rng = self.eval(node[2][0], sheet)
            if not (isinstance(rng, tuple) and rng[0] == 'range'):
                raise Err('index on non-range')
            s_, a_, b_ = rng[1], rng[2], rng[3]
            c1, r1 = col_row(a_)
            c2, r2 = col_row(b_)
            rows = max(r1, r2) - min(r1, r2) + 1
            cols = max(c1, c2) - min(c1, c2) + 1
            ri = int(num(self.eval(node[2][1], sheet))) if len(node[2]) > 1 else 1
            ci = int(num(self.eval(node[2][2], sheet))) if len(node[2]) > 2 else 1
            if len(node[2]) == 2 and cols == 1:
                ci, ri = 1, ri
            elif len(node[2]) == 2 and rows == 1:
                ci, ri = ri, 1
            if not (1 <= ri <= rows and 1 <= ci <= cols):
                raise Err('index out of range')
            return s_, f'{col_name(min(c1, c2) + ci - 1)}{min(r1, r2) + ri - 1}'
        raise Err('a computed range end must be a cell or an INDEX')

    def map1(self, v, f):
        """Element-wise for a one-argument function, so ABS over an array
        literal inside SUMPRODUCT behaves the way Excel does."""
        if isinstance(v, tuple) and v[0] == 'arr':
            return ('arr', [[f(x) for x in row] for row in v[1]])
        if isinstance(v, tuple) and v[0] == 'range' and self.array_ctx:
            vals = self.range_values(v[1], v[2], v[3])
            return ('arr', [[f(x) for x in vals]])
        return f(v)

    def intersect(self, v):
        """Implicit intersection: a range in a one-value context becomes the
        cell in this formula's own row or column, as Excel does."""
        if not (isinstance(v, tuple) and v[0] in ('range', 'arr')):
            return v
        cur = getattr(self, 'cur', None)
        if v[0] == 'arr':
            rows_ = v[1]
            if len(rows_) == 1 and len(rows_[0]) == 1:
                return rows_[0][0]
            raise Err('array where one value is expected')
        _, a, b = v
        c1, r1 = col_row(a)
        c2, r2 = col_row(b)
        lo_c, hi_c = min(c1, c2), max(c1, c2)
        lo_r, hi_r = min(r1, r2), max(r1, r2)
        if lo_c == hi_c and lo_r == hi_r:
            return self.cell(v[1], f'{col_name(lo_c)}{lo_r}')
        if cur is None:
            raise Err('range where one value is expected')
        _, cur_ref = cur
        cur_c, cur_r = col_row(cur_ref)
        if lo_r == hi_r and lo_c <= cur_c <= hi_c:
            return self.cell(v[1], f'{col_name(cur_c)}{lo_r}')
        if lo_c == hi_c and lo_r <= cur_r <= hi_r:
            return self.cell(v[1], f'{col_name(lo_c)}{cur_r}')
        raise Err('range where one value is expected')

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
            # A leading minus on an array stays an array, which is what
            # SUMPRODUCT(--(range=1)) depends on.
            return self.map1(self.eval(node[1], sheet), lambda x: -num(x))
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
            if not target:
                lower = getattr(self.wb, 'names_lc', None)
                if lower is None:
                    lower = {k.lower(): v for k, v in self.wb.names.items()}
                    self.wb.names_lc = lower
                target = lower.get(name.lower())
            if target:
                try:
                    s, a, b = split_ref(target)
                except Err:
                    # A defined name may hold a formula (ke, ld_tens, ke_t). Those
                    # are evaluated like any other expression.
                    return self.eval(parse_formula(target.lstrip('=')), sheet)
                if b:
                    return ('range', s or sheet, a, b)
                return self.cell(s or sheet, a)
            raise Err(f'unknown name {name}')
        if kind == 'bin':
            op = node[1]
            l = self.eval(node[2], sheet)
            r = self.eval(node[3], sheet)
            if self.array_ctx == 0:
                l = self.intersect(l)
                r = self.intersect(r)
            if isinstance(l, tuple) and l[0] == 'range':
                l = ('arr', [self.range_values(l[1], l[2], l[3])])
            if isinstance(r, tuple) and r[0] == 'range':
                r = ('arr', [self.range_values(r[1], r[2], r[3])])
            ll, rl = as_list(l), as_list(r)
            if ll is not None or rl is not None:
                # Element-wise, the way SUMPRODUCT reads a range compared with a
                # scalar. A range on one side only broadcasts the other side.
                ll = ll if ll is not None else [l]
                rl = rl if rl is not None else [r]
                n = max(len(ll), len(rl))
                if len(ll) not in (1, n) or len(rl) not in (1, n):
                    raise Err('shape mismatch')
                return ('arr', [[bin_scalar(op, ll[i if len(ll) > 1 else 0],
                                            rl[i if len(rl) > 1 else 0])
                                 for i in range(n)]])
            return bin_scalar(op, l, r)
        if kind == 'colon':
            # A range whose far end is computed, as in $BM$6:INDEX($BO$6:$BO$21,$BD$15).
            s1, a1 = self.addr(node[1], sheet)
            s2, a2 = self.addr(node[2], sheet)
            return ('range', s1 or s2, a1, a2)
        if kind == 'array':
            return ('arr', [[self.eval(x, sheet) for x in row] for row in node[1]])
        if kind == 'call':
            if node[1] in ('SUMPRODUCT', 'SUMIF', 'SUMIFS', 'COUNTIFS'):
                self.array_ctx += 1
                try:
                    return self.call(node[1], node[2], sheet)
                finally:
                    self.array_ctx -= 1
            return self.call(node[1], node[2], sheet)
        raise Err(f'bad node {kind}')

    def call(self, fn, arg_nodes, sheet):
        def val(i):
            return self.eval(arg_nodes[i], sheet)

        def flat(i):
            v = val(i)
            if isinstance(v, tuple) and v[0] == 'range':
                return [x for x in self.range_values(v[1], v[2], v[3]) if x is not None]
            if isinstance(v, tuple) and v[0] == 'arr':
                return [x for row in v[1] for x in row if x is not None]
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

        if fn in ('TRUE', 'FALSE'):
            return fn == 'TRUE'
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
            return self.map1(val(0), lambda x: abs(num(x)))
        if fn == 'SQRT':
            def _sqrt(x):
                v = num(x)
                if v < 0:
                    raise Err('sqrt')
                return math.sqrt(v)
            return self.map1(val(0), _sqrt)
        if fn == 'PI':
            return math.pi
        if fn == 'ROUND':
            d = int(num(val(1))) if len(arg_nodes) > 1 else 0
            return self.map1(val(0), lambda x: round_half_away(num(x), d))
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
            return self.map1(val(0), lambda x: math.floor(num(x)))
        if fn == 'MOD':
            b = num(val(1))
            return self.map1(val(0), lambda x: num(x) - b * math.floor(num(x) / b))
        if fn == 'SIN':
            return self.map1(val(0), lambda x: math.sin(num(x)))
        if fn == 'COS':
            return self.map1(val(0), lambda x: math.cos(num(x)))
        if fn == 'ATAN2':
            return math.atan2(num(val(0)), num(val(1)))
        if fn == 'ISNUMBER':
            return self.map1(val(0), lambda x: isinstance(x, (int, float))
                             and not isinstance(x, bool))
        if fn == 'ISTEXT':
            return self.map1(val(0), lambda x: isinstance(x, str))
        if fn == 'ISERROR':
            try:
                v = val(0)
                return self.map1(v, lambda x: isinstance(x, str) and x.startswith('#'))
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
            r = round_half_away(v, dec)
            body = f'{abs(r):,.{dec}f}' if ',' in fmt else f'{abs(r):.{dec}f}'
            return ('-' + body) if r < 0 else body
        if fn == 'CHOOSE':
            k = int(num(val(0)))
            if k < 1 or k >= len(arg_nodes):
                raise Err('choose')
            return val(k)
        if fn == 'INDEX':
            rng = val(0)
            if isinstance(rng, tuple) and rng[0] == 'arr':
                rows_ = rng[1]
                ri = int(num(val(1))) if len(arg_nodes) > 1 else 1
                ci = int(num(val(2))) if len(arg_nodes) > 2 else 1
                if len(arg_nodes) == 2:
                    if len(rows_) == 1:
                        ci, ri = ri, 1
                if not (1 <= ri <= len(rows_) and 1 <= ci <= len(rows_[0])):
                    raise Err('index out of range')
                return rows_[ri - 1][ci - 1]
            if not (isinstance(rng, tuple) and rng[0] == 'range'):
                raise Err('index on non-range')
            s, a, b = rng[1], rng[2], rng[3]
            c1, r1 = col_row(a)
            c2, r2 = col_row(b)
            rows = max(r1, r2) - min(r1, r2) + 1
            cols = max(c1, c2) - min(c1, c2) + 1
            ri = int(num(val(1))) if len(arg_nodes) > 1 else 1
            ci = int(num(val(2))) if len(arg_nodes) > 2 else 1
            if len(arg_nodes) == 2 and cols == 1:
                ci, ri = 1, ri
            elif len(arg_nodes) == 2 and rows == 1:
                # A one-row range is indexed along its columns, the way Excel
                # reads INDEX(B6:G6, 3).
                ci, ri = ri, 1
            if ri == 0 or ci == 0:
                # Excel returns the whole row or column as an array when the
                # index is zero.
                lo_c, lo_r = min(c1, c2), min(r1, r2)
                if ri == 0 and ci == 0:
                    return ('arr', [[self.cell(s, f'{col_name(lo_c + cc)}{lo_r + rr}')
                                     for cc in range(cols)] for rr in range(rows)])
                if ri == 0:
                    return ('arr', [[self.cell(s, f'{col_name(lo_c + ci - 1)}{lo_r + rr}')]
                                    for rr in range(rows)])
                return ('arr', [[self.cell(s, f'{col_name(lo_c + cc)}{lo_r + ri - 1}')
                                 for cc in range(cols)]])
            if not (1 <= ri <= rows and 1 <= ci <= cols):
                if os.environ.get('GC_DEBUG_INDEX'):
                    print(f'INDEX out of range: range={s}!{a}:{b} rows={rows} cols={cols} ri={ri} ci={ci} cur={getattr(self, "cur", None)}')
                raise Err('index out of range')
            return self.cell(s, f'{col_name(min(c1,c2)+ci-1)}{min(r1,r2)+ri-1}')
        if fn == 'MATCH':
            target = val(0)
            rng = val(1)
            if isinstance(rng, tuple) and rng[0] == 'arr':
                vals = [x for row in rng[1] for x in row]
            elif isinstance(rng, tuple) and rng[0] == 'range':
                vals = self.range_values(rng[1], rng[2], rng[3])
            else:
                raise Err('match on non-range')
            # The third argument decides the search, and omitting it means 1,
            # not 0: an approximate match over ascending values. Reading it as
            # an exact match turns every banded lookup into #N/A.
            mt = int(num(val(2))) if len(arg_nodes) > 2 else 1
            if mt == 0:
                for k, v in enumerate(vals, start=1):
                    if cmp_vals(v, target)[0] == cmp_vals(v, target)[1]:
                        return float(k)
            else:
                best = None
                for k, v in enumerate(vals, start=1):
                    if v is None:
                        continue
                    try:
                        a, b = num(v), num(target)
                    except Err:
                        a, b = cmp_vals(v, target)
                    if (mt > 0 and a <= b) or (mt < 0 and a >= b):
                        best = k
                if best is not None:
                    return float(best)
            if os.environ.get('GC_DEBUG_MATCH'):
                print(f'MATCH #N/A target={target!r} mt={mt} vals={vals[:6]!r} '
                      f'cur={getattr(self, "cur", None)}')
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
        if fn in ('SUMIF', 'SUMIFS'):
            if fn == 'SUMIF':
                # Excel's SUMIF is (range, criteria, [sum_range]); the range
                # comes first, unlike SUMIFS.
                crit_rng = val(0)
                crit = text(val(1))
                sum_rng = val(2) if len(arg_nodes) > 2 else crit_rng
                pairs = [(crit_rng, crit)]
            else:
                sum_rng = val(0)
                pairs = [(val(1 + 2 * i), text(val(2 + 2 * i)))
                         for i in range((len(arg_nodes) - 1) // 2)]
            if not (isinstance(sum_rng, tuple) and sum_rng[0] == 'range'):
                raise Err('sumifs on non-range')
            sums = self.range_values(sum_rng[1], sum_rng[2], sum_rng[3])
            cols = []
            for rng, crit in pairs:
                if not (isinstance(rng, tuple) and rng[0] == 'range'):
                    raise Err('sumifs on non-range')
                cols.append((self.range_values(rng[1], rng[2], rng[3]), crit))
            n = min([len(sums)] + [len(c[0]) for c in cols])
            total = 0.0
            for k in range(n):
                if all(matches(c[0][k], c[1]) for c in cols):
                    try:
                        total += num(sums[k])
                    except Err:
                        pass
            return total
        if fn == 'COUNTIFS':
            pairs = len(arg_nodes) // 2
            cols = []
            for i in range(pairs):
                rng = val(2 * i)
                if not (isinstance(rng, tuple) and rng[0] == 'range'):
                    raise Err('countifs on non-range')
                cols.append((self.range_values(rng[1], rng[2], rng[3]),
                             text(val(2 * i + 1))))
            n = min(len(c[0]) for c in cols)
            return float(sum(1 for k in range(n)
                             if all(matches(c[0][k], c[1]) for c in cols)))
        if fn in ('CEILING', 'FLOOR'):
            sig = num(val(1)) if len(arg_nodes) > 1 else 1.0

            def _round_sig(x):
                if sig == 0:
                    return 0.0
                q = num(x) / abs(sig)
                q = math.ceil(q - 1e-12) if fn == 'CEILING' else math.floor(q + 1e-12)
                return q * abs(sig)

            return self.map1(val(0), _round_sig)
        if fn == 'SMALL':
            vs = sorted(nums(0))
            k = int(num(val(1)))
            if not (1 <= k <= len(vs)):
                raise Err('#NUM')
            return vs[k - 1]
        if fn == 'LARGE':
            vs = sorted(nums(0), reverse=True)
            k = int(num(val(1)))
            if not (1 <= k <= len(vs)):
                raise Err('#NUM')
            return vs[k - 1]
        if fn == 'SUBSTITUTE':
            src = text(val(0))
            old = text(val(1))
            new = text(val(2))
            if len(arg_nodes) > 3:
                k = int(num(val(3)))
                parts = src.split(old)
                if 1 <= k < len(parts):
                    return old.join(parts[:k]) + new + old.join(parts[k:])
                return src
            return src.replace(old, new)
        if fn == 'HYPERLINK':
            return text(val(1)) if len(arg_nodes) > 1 else text(val(0))
        if fn == 'EXACT':
            return text(val(0)) == text(val(1))
        if fn == 'SUMPRODUCT' and False:
            pass
        if fn == 'N':
            v = val(0)
            if isinstance(v, bool):
                return 1.0 if v else 0.0
            if isinstance(v, (int, float)):
                return float(v)
            return 0.0
        if fn == 'MID':
            src = text(val(0))
            start = int(num(val(1)))
            length = int(num(val(2)))
            return src[max(0, start - 1):max(0, start - 1) + max(0, length)]
        if fn == 'CHAR':
            return chr(int(num(val(0))))
        if fn == 'TRIM':
            return ' '.join(text(val(0)).split())
        if fn == 'UPPER':
            return text(val(0)).upper()
        if fn == 'LOWER':
            return text(val(0)).lower()
        if fn == 'REPT':
            return text(val(0)) * int(num(val(1)))
        if fn == 'RADIANS':
            return self.map1(val(0), lambda x: math.radians(num(x)))
        if fn == 'DEGREES':
            return self.map1(val(0), lambda x: math.degrees(num(x)))
        if fn in ('ASIN', 'ACOS', 'TAN', 'EXP', 'LN'):
            f = {'ASIN': math.asin, 'ACOS': math.acos, 'TAN': math.tan,
                 'EXP': math.exp, 'LN': math.log}[fn]
            return self.map1(val(0), lambda x: f(num(x)))
        if fn == 'LOG10':
            return self.map1(val(0), lambda x: math.log10(num(x)))
        if fn == 'SIGN':
            return self.map1(val(0), lambda x: (num(x) > 0) - (num(x) < 0))
        if fn == 'ATAN':
            return math.atan(num(val(0)))
        if fn == 'COUNT':
            return float(sum(len(nums(i)) for i in range(len(arg_nodes))))
        if fn in ('ROW', 'COLUMN'):
            cur = getattr(self, 'cur', None)
            if len(arg_nodes) == 0:
                if cur is None:
                    raise Err('ROW without a current cell')
                c_, r_ = col_row(cur[1])
            else:
                node = arg_nodes[0]
                rng = None
                try:
                    rng = self.eval(node, sheet)
                except Err:
                    rng = None
                if isinstance(rng, tuple) and rng[0] == 'range':
                    # ROW(range) is an array of row numbers, which is what
                    # SUMPRODUCT(MAX((MOD(ROW(range)-ROW(INDEX(range,1)),n)+1=k)*range))
                    # relies on.
                    c1, r1 = col_row(rng[2])
                    c2, r2 = col_row(rng[3])
                    lo_r, hi_r = min(r1, r2), max(r1, r2)
                    lo_c, hi_c = min(c1, c2), max(c1, c2)
                    if fn == 'ROW':
                        return ('arr', [[float(rr) for _ in range(lo_c, hi_c + 1)]
                                        for rr in range(lo_r, hi_r + 1)])
                    return ('arr', [[float(cc) for cc in range(lo_c, hi_c + 1)]
                                    for _ in range(lo_r, hi_r + 1)])
                _, a_ = self.addr(node, sheet)
                c_, r_ = col_row(a_)
            return float(r_ if fn == 'ROW' else c_)
        raise Err(f'unhandled function {fn}')


def matches(v, crit):
    crit = crit.strip()
    if crit.startswith('"') and crit.endswith('"'):
        crit = crit[1:-1]
    m = re.match(r'^(<=|>=|<>|<|>|=)(.*)$', crit)
    if m:
        op, rest = m.group(1), m.group(2)
        try:
            target = float(rest)
        except ValueError:
            target = rest
        if isinstance(target, float):
            try:
                x = num(v)
            except Err:
                return False
        else:
            x = text(v)
        return {'=': x == target, '<>': x != target, '<': x < target,
                '>': x > target, '<=': x <= target, '>=': x >= target}[op]
    if '*' in crit or '?' in crit:
        pat = '^' + re.escape(crit).replace(r'\*', '.*').replace(r'\?', '.') + '$'
        return re.match(pat, text(v), re.I) is not None
    try:
        return num(v) == float(crit)
    except (Err, ValueError):
        return text(v) == crit


def coerce(v):
    """Values are typed when they are read, so this only normalises what came
    from JSON. It must not turn the text "5" into the number 5."""
    if v is None:
        return None
    if isinstance(v, bool):
        return v
    if isinstance(v, (int, float)):
        return float(v)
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


def round_half_away(x, d=0):
    """Excel's ROUND is half away from zero, so ROUND(0.5,0) is 1. Python's
    round() is half to even and returns 0, which quietly changes a bar count."""
    f = 10.0 ** d
    v = x * f
    if v >= 0:
        return math.floor(v + 0.5) / f
    return math.ceil(v - 0.5) / f


def type_rank(v):
    """Excel's ordering across types: every number sorts below every text value.

    A boolean is a number in a comparison, so TRUE=1 is TRUE, and it is above
    text only because text sorts above every number.
    """
    if isinstance(v, str):
        return 1
    return 0


def cmp_vals(a, b):
    """Compare two values the way Excel does.

    The parts that matter and are easy to get wrong: text sorts above every
    number, so IF("">0,...) takes the true branch in Excel; an empty cell is
    zero against a number and an empty string against text; text comparison is
    case-insensitive; and a boolean sorts above any text.
    """
    if a is None and b is None:
        return 0.0, 0.0
    if a is None:
        a = '' if isinstance(b, str) else 0.0
    if b is None:
        b = '' if isinstance(a, str) else 0.0
    ra, rb = type_rank(a), type_rank(b)
    if ra != rb:
        return ra, rb
    if ra == 0:
        return num(a), num(b)  # num() folds TRUE and FALSE to 1 and 0
    if ra == 1:
        # Excel compares text without regard to case.
        return text(a).lower(), text(b).lower()
    return (1.0 if a else 0.0), (1.0 if b else 0.0)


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


def run_with_big_stack(fn, argv):
    """Formula chains here run thousands of cells deep, so the work runs on a
    thread with a large stack rather than the default one."""
    import threading
    sys.setrecursionlimit(60000)
    threading.stack_size(128 * 1024 * 1024)
    box = {}
    def go():
        try:
            box['rc'] = fn(argv)
        except BaseException as e:  # noqa: BLE001 - reported, not swallowed
            box['err'] = e
    t = threading.Thread(target=go)
    t.start()
    t.join()
    if 'err' in box:
        raise box['err']
    return box['rc']


if __name__ == '__main__':
    sys.exit(run_with_big_stack(main, sys.argv))
