// The evaluator: it computes a cell from the workbook's own formula.
//
// This is a port of the build-side evaluator, kept deliberately close to it,
// because the two have to agree on every number a screen shows. Where the port
// is wider it is wider on purpose and says so.

import 'dart:math' as math;

import 'graph.dart';
import 'parser.dart';
import 'value.dart';

final RegExp _refRe = RegExp(
  r"^(?:(?<sheet>'(?:[^']|'')+'|[^!]+)!)?(?<a>\$?[A-Z]{1,3}\$?\d+)(?::(?<b>\$?[A-Z]{1,3}\$?\d+))?$",
);

/// sheet, first cell, last cell (empty when it is a single cell).
List<String> splitRef(String ref) {
  final m = _refRe.firstMatch(ref);
  if (m == null) throw EvalErr('bad ref $ref');
  var sheet = m.namedGroup('sheet');
  if (sheet != null) {
    // A quoted sheet name keeps its quotes in the reference; the sheet itself
    // does not have them.
    if (sheet.startsWith("'") && sheet.endsWith("'") && sheet.length > 1) {
      sheet = sheet.substring(1, sheet.length - 1);
    }
    sheet = sheet.replaceAll("''", "'");
  }
  return [
    sheet ?? '',
    m.namedGroup('a')!.replaceAll(r'$', ''),
    (m.namedGroup('b') ?? '').replaceAll(r'$', ''),
  ];
}

List<int> colRow(String ref) {
  final m = RegExp(r'^([A-Z]+)(\d+)$').firstMatch(ref);
  if (m == null) throw EvalErr('bad address $ref');
  var col = 0;
  for (final ch in m.group(1)!.codeUnits) {
    col = col * 26 + (ch - 64);
  }
  return [col, int.parse(m.group(2)!)];
}

String colName(int n) {
  var s = '';
  while (n > 0) {
    final r = (n - 1) % 26;
    n = (n - 1) ~/ 26;
    s = String.fromCharCode(65 + r) + s;
  }
  return s;
}

class Evaluator {
  Evaluator(this.wb, this.sheet);

  final Workbook wb;
  final String sheet;
  final Map<String, V> _memo = {};
  final Set<String> _visiting = {};

  /// Cells the person changed on a screen. An override replaces what the
  /// workbook holds for that cell, and every formula that reads it sees the
  /// new value, which is the whole point of computing the sheet rather than
  /// transcribing it.
  final Map<String, V> overrides = {};

  void setInput(String sheetName, String ref, V value) {
    // A stored-only workbook is not recalculated, so an override would only
    // change the number on screen without changing the sheet it came from.
    if (wb.storedOnly) return;
    overrides['$sheetName!$ref'] = value;
    _memo.clear();
  }

  void clearInputs() {
    overrides.clear();
    _memo.clear();
  }

  /// Excel keeps a range as an array inside SUMPRODUCT, SUMIF, SUMIFS and
  /// COUNTIFS and collapses it elsewhere by implicit intersection.
  int arrayCtx = 0;
  String? curSheet;
  String? curRef;

  V cell(String? sheetIn, String ref) {
    final s = sheetIn == null || sheetIn.isEmpty ? sheet : sheetIn;
    final key = '$s!$ref';
    final over = overrides[key];
    if (over != null) return over;
    final memo = _memo[key];
    if (memo != null) return memo;
    if (_visiting.contains(key)) throw EvalErr('circular $key');
    _visiting.add(key);
    final c = wb.sheet(s)[ref];
    V val;
    if (c == null) {
      val = const V.empty();
    } else if (wb.storedOnly) {
      // The file's own value, and nothing else. A formula is text here; it is
      // never parsed, never evaluated, and never used to fill a gap.
      val = c.cached;
    } else if (c.isFormula) {
      final prevSheet = curSheet;
      final prevRef = curRef;
      curSheet = s;
      curRef = ref;
      try {
        val = eval(parseFormula(c.formula!), s);
        // A formula that resolves to an empty cell shows 0 in Excel. Empty
        // cells stay empty inside comparisons, so the conversion is here.
        if (val.k == VK.empty) val = const V.num(0);
        // An array left in a single cell is #VALUE! in Excel.
        if (val.k == VK.arr) val = const V.err('#VALUE!');
      } on EvalErr catch (err) {
        // A breadcrumb trail: which cell failed, and inside which cell it was
        // reached. The first screen that shows a REVIEW needs this.
        throw EvalErr('$key -> ${err.message}');
      } finally {
        curSheet = prevSheet;
        curRef = prevRef;
        // A cell that raises must not stay marked as in progress, or every
        // later reader of it reports a false circular reference.
        _visiting.remove(key);
      }
    } else {
      val = c.cached;
    }
    _visiting.remove(key);
    _memo[key] = val;
    return val;
  }

  List<V> rangeValues(String s, String a, String b) {
    final ca = colRow(a);
    final cb = colRow(b);
    final loC = math.min(ca[0], cb[0]), hiC = math.max(ca[0], cb[0]);
    final loR = math.min(ca[1], cb[1]), hiR = math.max(ca[1], cb[1]);
    final out = <V>[];
    for (var r = loR; r <= hiR; r++) {
      for (var c = loC; c <= hiC; c++) {
        out.add(cell(s, '${colName(c)}$r'));
      }
    }
    return out;
  }

  /// Element-wise for a one-argument function, so ABS over an array literal
  /// inside SUMPRODUCT behaves the way Excel does.
  V map1(V v, V Function(V) f) {
    if (v.k == VK.arr) {
      return V.arr([
        for (final row in v.rows!) [for (final x in row) f(x)],
      ]);
    }
    if (v.k == VK.range && arrayCtx > 0) {
      return V.arr([rangeValues(v.sheet!, v.a!, v.bb!).map(f).toList()]);
    }
    return f(v);
  }

  /// Implicit intersection: a range in a one-value context becomes the cell in
  /// this formula's own row or column, as Excel does.
  V intersect(V v) {
    if (v.k != VK.range && v.k != VK.arr) return v;
    if (v.k == VK.arr) {
      final rows = v.rows!;
      if (rows.length == 1 && rows[0].length == 1) return rows[0][0];
      throw EvalErr('array where one value is expected');
    }
    final a = colRow(v.a!);
    final b = colRow(v.bb!);
    final loC = math.min(a[0], b[0]), hiC = math.max(a[0], b[0]);
    final loR = math.min(a[1], b[1]), hiR = math.max(a[1], b[1]);
    if (loC == hiC && loR == hiR) return cell(v.sheet, '${colName(loC)}$loR');
    if (curRef == null) throw EvalErr('range where one value is expected');
    final cur = colRow(curRef!);
    if (loR == hiR && loC <= cur[0] && cur[0] <= hiC) {
      return cell(v.sheet, '${colName(cur[0])}$loR');
    }
    if (loC == hiC && loR <= cur[1] && cur[1] <= hiR) {
      return cell(v.sheet, '${colName(loC)}${cur[1]}');
    }
    throw EvalErr('range where one value is expected');
  }

  /// Resolve a node to a cell address, for a range whose end is computed.
  List<String> addr(Node node, String s) {
    if (node.kind == NodeKind.name) {
      final target = wb.nameTarget(node.name);
      if (target == null) throw EvalErr('unknown name ${node.name}');
      return addr(parseFormula(target), s);
    }
    if (node.kind == NodeKind.ref) {
      final r = splitRef(node.name);
      if (r[2].isNotEmpty)
        throw EvalErr('a range used where a cell address is needed');
      return [r[0].isEmpty ? s : r[0], r[1]];
    }
    if (node.kind == NodeKind.call && node.name == 'INDEX') {
      final rng = eval(node.kids[0], s);
      if (rng.k != VK.range) throw EvalErr('index on non-range');
      final a = colRow(rng.a!);
      final b = colRow(rng.bb!);
      final rows =
          (a[1] > b[1] ? a[1] : b[1]) - (a[1] < b[1] ? a[1] : b[1]) + 1;
      final cols =
          (a[0] > b[0] ? a[0] : b[0]) - (a[0] < b[0] ? a[0] : b[0]) + 1;
      var ri = node.kids.length > 1 ? num(eval(node.kids[1], s)).toInt() : 1;
      var ci = node.kids.length > 2 ? num(eval(node.kids[2], s)).toInt() : 1;
      if (node.kids.length == 2 && cols == 1) {
        ci = 1;
      } else if (node.kids.length == 2 && rows == 1) {
        ci = ri;
        ri = 1;
      }
      if (!(ri >= 1 && ri <= rows && ci >= 1 && ci <= cols)) {
        throw EvalErr('index out of range');
      }
      final loC = math.min(a[0], b[0]), loR = math.min(a[1], b[1]);
      return [rng.sheet!, '${colName(loC + ci - 1)}${loR + ri - 1}'];
    }
    throw EvalErr('a computed range end must be a cell or an INDEX');
  }

  V eval(Node node, String sheetIn) {
    switch (node.kind) {
      case NodeKind.num:
        return V.num(node.value as double);
      case NodeKind.str:
        return V.str(node.value as String);
      case NodeKind.neg:
        // A leading minus on an array stays an array, which is what
        // SUMPRODUCT(--(range=1)) depends on.
        return map1(eval(node.kids[0], sheetIn), (x) => V.num(-num(x)));
      case NodeKind.ref:
        final r = splitRef(node.name);
        if (r[2].isNotEmpty)
          return V.range(r[0].isEmpty ? sheetIn : r[0], r[1], r[2]);
        return cell(r[0].isEmpty ? sheetIn : r[0], r[1]);
      case NodeKind.name:
        if (node.name == 'TRUE') return const V.boolean(true);
        if (node.name == 'FALSE') return const V.boolean(false);
        final target = wb.nameTarget(node.name);
        if (target == null) throw EvalErr('unknown name ${node.name}');
        final parts = _refRe.firstMatch(target);
        if (parts == null) {
          // A defined name may hold a formula (ke, ld_tens, ke_t). Those are
          // evaluated like any other expression.
          return eval(parseFormula(target), sheetIn);
        }
        final r = splitRef(target);
        if (r[2].isNotEmpty)
          return V.range(r[0].isEmpty ? sheetIn : r[0], r[1], r[2]);
        return cell(r[0].isEmpty ? sheetIn : r[0], r[1]);
      case NodeKind.bin:
        final op = node.op;
        if (op == ':') {
          // A range whose far end is computed, as in
          // $BM$6:INDEX($BO$6:$BO$21,$BD$15). The build-side evaluator cannot
          // read this shape; here it is a range like any other.
          final a1 = addr(node.kids[0], sheetIn);
          final a2 = addr(node.kids[1], sheetIn);
          return V.range(a1[0].isEmpty ? a2[0] : a1[0], a1[1], a2[1]);
        }
        var l = eval(node.kids[0], sheetIn);
        var r = eval(node.kids[1], sheetIn);
        if (arrayCtx == 0) {
          l = intersect(l);
          r = intersect(r);
        }
        if (l.k == VK.range) l = V.arr([rangeValues(l.sheet!, l.a!, l.bb!)]);
        if (r.k == VK.range) r = V.arr([rangeValues(r.sheet!, r.a!, r.bb!)]);
        final ll = asList(l);
        final rl = asList(r);
        if (ll != null || rl != null) {
          // Element-wise, the way SUMPRODUCT reads a range compared with a
          // scalar. A range on one side only broadcasts the other side.
          final lv = ll ?? [l];
          final rv = rl ?? [r];
          final n = math.max(lv.length, rv.length);
          if ((lv.length != 1 && lv.length != n) ||
              (rv.length != 1 && rv.length != n)) {
            throw EvalErr('shape mismatch');
          }
          return V.arr([
            [
              for (var i = 0; i < n; i++)
                binScalar(
                  op,
                  lv[lv.length > 1 ? i : 0],
                  rv[rv.length > 1 ? i : 0],
                ),
            ],
          ]);
        }
        return binScalar(op, l, r);
      case NodeKind.array:
        return V.arr([
          for (final row in node.rows) [for (final x in row) eval(x, sheetIn)],
        ]);
      case NodeKind.call:
        final wide =
            node.name == 'SUMPRODUCT' ||
            node.name == 'SUMIF' ||
            node.name == 'SUMIFS' ||
            node.name == 'COUNTIFS';
        if (wide) {
          arrayCtx++;
          try {
            return call(node.name, node.kids, sheetIn);
          } finally {
            arrayCtx--;
          }
        }
        return call(node.name, node.kids, sheetIn);
    }
  }

  V binScalar(String op, V l, V r) {
    if (op == '&') return V.str(text(l) + text(r));
    if (op == '=' ||
        op == '<>' ||
        op == '<' ||
        op == '>' ||
        op == '<=' ||
        op == '>=') {
      final c = cmpVals(l, r);
      final a = c[0];
      final b = c[1];
      int cmp;
      if (a is String && b is String) {
        cmp = a.compareTo(b);
      } else {
        final x = a is double ? a : (a as int).toDouble();
        final y = b is double ? b : (b as int).toDouble();
        cmp = x < y ? -1 : (x > y ? 1 : 0);
      }
      return V.boolean(switch (op) {
        '=' => cmp == 0,
        '<>' => cmp != 0,
        '<' => cmp < 0,
        '>' => cmp > 0,
        '<=' => cmp <= 0,
        _ => cmp >= 0,
      });
    }
    final a = num(l);
    final b = num(r);
    switch (op) {
      case '+':
        return V.num(a + b);
      case '-':
        return V.num(a - b);
      case '*':
        return V.num(a * b);
      case '/':
        if (b == 0) throw EvalErr('#DIV/0!');
        return V.num(a / b);
      case '^':
        return V.num(math.pow(a, b).toDouble());
    }
    throw EvalErr('bad operator $op');
  }

  /// The values of an array, or null when the value is not one.
  List<V>? asList(V v) {
    if (v.k == VK.range)
      throw EvalErr('range in a context that needs one value');
    if (v.k == VK.arr) return [for (final row in v.rows!) ...row];
    return null;
  }

  V call(String fn, List<Node> args, String sheetIn) {
    V val(int i) => eval(args[i], sheetIn);

    List<V> flat(int i) {
      final v = val(i);
      if (v.k == VK.range) {
        return rangeValues(
          v.sheet!,
          v.a!,
          v.bb!,
        ).where((x) => x.k != VK.empty).toList();
      }
      if (v.k == VK.arr) {
        return [for (final row in v.rows!) ...row]
            .where((x) => x.k != VK.empty)
            .toList();
      }
      return [v];
    }

    List<double> numsOf(int i) {
      final out = <double>[];
      for (final x in flat(i)) {
        switch (x.k) {
          case VK.boolean:
            out.add(x.b! ? 1.0 : 0.0);
          case VK.num:
            out.add(x.n!);
          case VK.str:
            final d = double.tryParse(x.s!);
            if (d != null) out.add(d);
          default:
            break;
        }
      }
      return out;
    }

    List<double> allNums() {
      final out = <double>[];
      for (var i = 0; i < args.length; i++) {
        out.addAll(numsOf(i));
      }
      return out;
    }

    switch (fn) {
      case 'TRUE':
        return const V.boolean(true);
      case 'FALSE':
        return const V.boolean(false);
      case 'IF':
        return truthy(val(0))
            ? val(1)
            : (args.length > 2 ? val(2) : const V.boolean(false));
      case 'IFERROR':
        try {
          final v = val(0);
          if (v.k == VK.err) return val(1);
          if (v.k == VK.str && v.s!.startsWith('#')) return val(1);
          return v;
        } on EvalErr {
          return val(1);
        }
      case 'AND':
        for (var i = 0; i < args.length; i++) {
          for (final x in flat(i)) {
            if (!truthy(x)) return const V.boolean(false);
          }
        }
        return const V.boolean(true);
      case 'OR':
        for (var i = 0; i < args.length; i++) {
          for (final x in flat(i)) {
            if (truthy(x)) return const V.boolean(true);
          }
        }
        return const V.boolean(false);
      case 'NOT':
        return V.boolean(!truthy(val(0)));
      case 'MAX':
        final vs = allNums();
        return V.num(vs.isEmpty ? 0.0 : vs.reduce(math.max));
      case 'MIN':
        final vs = allNums();
        return V.num(vs.isEmpty ? 0.0 : vs.reduce(math.min));
      case 'SUM':
        return V.num(allNums().fold<double>(0.0, (a, b) => a + b));
      case 'SUMPRODUCT':
        final cols = [for (var i = 0; i < args.length; i++) numsOf(i)];
        final n = cols.map((c) => c.length).reduce(math.min);
        var total = 0.0;
        for (var k = 0; k < n; k++) {
          var p = 1.0;
          for (final c in cols) {
            p *= c[k];
          }
          total += p;
        }
        return V.num(total);
      case 'AVERAGE':
        final vs = allNums();
        return V.num(
          vs.isEmpty ? 0.0 : vs.fold(0.0, (a, b) => a + b) / vs.length,
        );
      case 'MEDIAN':
        final vs = allNums()..sort();
        if (vs.isEmpty) return const V.num(0);
        final m = vs.length ~/ 2;
        return V.num(vs.length.isOdd ? vs[m] : (vs[m - 1] + vs[m]) / 2);
      case 'ABS':
        return map1(val(0), (x) => V.num(num(x).abs()));
      case 'SQRT':
        return map1(val(0), (x) {
          final v = num(x);
          if (v < 0) throw EvalErr('#NUM!');
          return V.num(math.sqrt(v));
        });
      case 'PI':
        return V.num(math.pi);
      case 'ROUND':
        final d = args.length > 1 ? num(val(1)).toInt() : 0;
        return map1(val(0), (x) => V.num(roundHalfAway(num(x), d)));
      case 'ROUNDUP':
        final d = args.length > 1 ? num(val(1)).toInt() : 0;
        final f = math.pow(10, d).toDouble();
        return V.num((num(val(0)) * f - 1e-9).ceilToDouble() / f);
      case 'ROUNDDOWN':
        final d = args.length > 1 ? num(val(1)).toInt() : 0;
        final f = math.pow(10, d).toDouble();
        return V.num((num(val(0)) * f + 1e-9).floorToDouble() / f);
      case 'INT':
        return map1(val(0), (x) => V.num(num(x).floorToDouble()));
      case 'MOD':
        final b = num(val(1));
        return map1(
          val(0),
          (x) => V.num(num(x) - b * (num(x) / b).floorToDouble()),
        );
      case 'SIN':
        return map1(val(0), (x) => V.num(math.sin(num(x))));
      case 'COS':
        return map1(val(0), (x) => V.num(math.cos(num(x))));
      case 'ATAN2':
        return V.num(math.atan2(num(val(0)), num(val(1))));
      case 'ISNUMBER':
        return map1(
          val(0),
          (x) => V.boolean(x.k == VK.num || x.k == VK.boolean),
        );
      case 'ISTEXT':
        return map1(val(0), (x) => V.boolean(x.k == VK.str));
      case 'ISERROR':
        try {
          return map1(
            val(0),
            (x) => V.boolean(
              x.k == VK.err || (x.k == VK.str && x.s!.startsWith('#')),
            ),
          );
        } on EvalErr {
          return const V.boolean(true);
        }
      case 'NA':
        return const V.err('#N/A');
      case 'LEFT':
        final str = text(val(0));
        final n = args.length > 1 ? num(val(1)).toInt() : 1;
        return V.str(n >= str.length ? str : str.substring(0, n < 0 ? 0 : n));
      case 'LEN':
        return V.num(text(val(0)).length.toDouble());
      case 'TEXT':
        final v = num(val(0));
        final fmt = text(val(1));
        final dot = fmt.indexOf('.');
        final dec = dot < 0
            ? 0
            : RegExp('0').allMatches(fmt.substring(dot + 1)).length;
        final r = roundHalfAway(v, dec);
        var body = r.abs().toStringAsFixed(dec);
        if (fmt.contains(',')) body = _grouped(r.abs(), dec);
        return V.str(r < 0 ? '-$body' : body);
      case 'CHOOSE':
        final k = num(val(0)).toInt();
        if (k < 1 || k >= args.length) throw EvalErr('#VALUE!');
        return val(k);
    }
    return _callRest(fn, args, sheetIn, val, flat, numsOf, allNums);
  }

  V _callRest(
    String fn,
    List<Node> args,
    String sheetIn,
    V Function(int) val,
    List<V> Function(int) flat,
    List<double> Function(int) numsOf,
    List<double> Function() allNums,
  ) {
    switch (fn) {
      case 'INDEX':
        final rng = val(0);
        var ri = args.length > 1 ? num(val(1)).toInt() : 1;
        var ci = args.length > 2 ? num(val(2)).toInt() : 1;
        if (rng.k == VK.arr) {
          final rows = rng.rows!;
          if (args.length == 2 && rows.length == 1) {
            ci = ri;
            ri = 1;
          }
          if (!(ri >= 1 &&
              ri <= rows.length &&
              ci >= 1 &&
              ci <= rows[0].length)) {
            throw EvalErr('#REF!');
          }
          return rows[ri - 1][ci - 1];
        }
        if (rng.k != VK.range) throw EvalErr('#VALUE!');
        final a = colRow(rng.a!);
        final b = colRow(rng.bb!);
        final rows =
            (a[1] > b[1] ? a[1] : b[1]) - (a[1] < b[1] ? a[1] : b[1]) + 1;
        final cols =
            (a[0] > b[0] ? a[0] : b[0]) - (a[0] < b[0] ? a[0] : b[0]) + 1;
        if (args.length == 2 && cols == 1) {
          ci = 1;
        } else if (args.length == 2 && rows == 1) {
          // A one-row range is indexed along its columns, the way Excel reads
          // INDEX(B6:G6, 3).
          ci = ri;
          ri = 1;
        }
        final loC = math.min(a[0], b[0]), loR = math.min(a[1], b[1]);
        if (ri == 0 || ci == 0) {
          // Excel returns the whole row or column as an array when the index
          // is zero.
          if (ri == 0 && ci == 0) {
            return V.arr([
              for (var rr = 0; rr < rows; rr++)
                [
                  for (var cc = 0; cc < cols; cc++)
                    cell(rng.sheet, '${colName(loC + cc)}${loR + rr}'),
                ],
            ]);
          }
          if (ri == 0) {
            return V.arr([
              for (var rr = 0; rr < rows; rr++)
                [cell(rng.sheet, '${colName(loC + ci - 1)}${loR + rr}')],
            ]);
          }
          return V.arr([
            [
              for (var cc = 0; cc < cols; cc++)
                cell(rng.sheet, '${colName(loC + cc)}${loR + ri - 1}'),
            ],
          ]);
        }
        if (!(ri >= 1 && ri <= rows && ci >= 1 && ci <= cols))
          throw EvalErr('#REF!');
        return cell(rng.sheet, '${colName(loC + ci - 1)}${loR + ri - 1}');
      case 'MATCH':
        final target = val(0);
        final rng = val(1);
        List<V> vals;
        if (rng.k == VK.arr) {
          vals = [for (final row in rng.rows!) ...row];
        } else if (rng.k == VK.range) {
          vals = rangeValues(rng.sheet!, rng.a!, rng.bb!);
        } else {
          throw EvalErr('#N/A');
        }
        // The third argument decides the search, and omitting it means 1, not
        // 0: an approximate match over ascending values.
        final mt = args.length > 2 ? num(val(2)).toInt() : 1;
        if (mt == 0) {
          for (var k = 0; k < vals.length; k++) {
            final c = cmpVals(vals[k], target);
            final eq = (c[0] is String)
                ? (c[0] as String) == (c[1] as String)
                : (c[0] as double) == (c[1] as double);
            if (eq) return V.num((k + 1).toDouble());
          }
        } else {
          int? best;
          for (var k = 0; k < vals.length; k++) {
            final v = vals[k];
            if (v.k == VK.empty) continue;
            double a;
            double b;
            try {
              a = num(v);
              b = num(target);
            } on EvalErr {
              final c = cmpVals(v, target);
              a = c[0] is String ? 0 : (c[0] as double);
              b = c[1] is String ? 0 : (c[1] as double);
            }
            if ((mt > 0 && a <= b) || (mt < 0 && a >= b)) best = k;
          }
          if (best != null) return V.num((best + 1).toDouble());
        }
        throw EvalErr('#N/A');
      case 'LOOKUP':
        final target = num(val(0));
        final arr = numsOf(1);
        final res = args.length > 2 ? numsOf(2) : arr;
        int? best;
        for (var k = 0; k < arr.length; k++) {
          if (arr[k] <= target + 1e-12) best = k;
        }
        if (best == null) throw EvalErr('#N/A');
        return V.num(res[best]);
      case 'COUNTIF':
        final rng = val(0);
        final crit = text(val(1));
        if (rng.k != VK.range) throw EvalErr('#VALUE!');
        final vals = rangeValues(rng.sheet!, rng.a!, rng.bb!);
        return V.num(vals.where((v) => matches(v, crit)).length.toDouble());
      case 'SUMIF':
      case 'SUMIFS':
        V sumRng;
        final pairs = <List<Object>>[];
        if (fn == 'SUMIF') {
          // Excel's SUMIF is (range, criteria, [sum_range]); the range comes
          // first, unlike SUMIFS.
          final critRng = val(0);
          final crit = text(val(1));
          sumRng = args.length > 2 ? val(2) : critRng;
          pairs.add([critRng, crit]);
        } else {
          sumRng = val(0);
          for (var i = 0; i < (args.length - 1) ~/ 2; i++) {
            pairs.add([val(1 + 2 * i), text(val(2 + 2 * i))]);
          }
        }
        if (sumRng.k != VK.range) throw EvalErr('#VALUE!');
        final sums = rangeValues(sumRng.sheet!, sumRng.a!, sumRng.bb!);
        final cols = <List<Object>>[];
        for (final p in pairs) {
          final rng = p[0] as V;
          if (rng.k != VK.range) throw EvalErr('#VALUE!');
          cols.add([rangeValues(rng.sheet!, rng.a!, rng.bb!), p[1] as String]);
        }
        var n = sums.length;
        for (final c in cols) {
          n = math.min(n, (c[0] as List<V>).length);
        }
        var total = 0.0;
        for (var k = 0; k < n; k++) {
          var ok = true;
          for (final c in cols) {
            if (!matches((c[0] as List<V>)[k], c[1] as String)) {
              ok = false;
              break;
            }
          }
          if (ok) {
            try {
              total += num(sums[k]);
            } on EvalErr {
              // A text cell in the sum range adds nothing, as in Excel.
            }
          }
        }
        return V.num(total);
      case 'COUNTIFS':
        // A criteria that is itself a range or array is Excel's element-wise
        // form: COUNTIFS returns one count per criteria element, which is what
        // SUMPRODUCT(...(COUNTIFS(range,range&"")>1)) reads to find duplicates.
        final pairs = args.length ~/ 2;
        final rangeVals = <List<V>>[];
        final crits = <List<String>>[];
        for (var i = 0; i < pairs; i++) {
          final rng = val(2 * i);
          if (rng.k != VK.range) throw EvalErr('#VALUE!');
          rangeVals.add(rangeValues(rng.sheet!, rng.a!, rng.bb!));
          final c = val(2 * i + 1);
          if (c.k == VK.arr) {
            crits.add([for (final row in c.rows!) ...row.map(text)]);
          } else if (c.k == VK.range) {
            crits.add(rangeValues(c.sheet!, c.a!, c.bb!).map(text).toList());
          } else {
            crits.add([text(c)]);
          }
        }
        var n = -1;
        for (final r in rangeVals) {
          n = n < 0 ? r.length : math.min(n, r.length);
        }
        var m = 1;
        for (final c in crits) {
          m = math.max(m, c.length);
        }
        final counts = <double>[];
        for (var j = 0; j < m; j++) {
          var count = 0;
          for (var k = 0; k < n; k++) {
            var ok = true;
            for (var i = 0; i < pairs; i++) {
              final crit = crits[i][crits[i].length == 1 ? 0 : j];
              if (!matches(rangeVals[i][k], crit)) {
                ok = false;
                break;
              }
            }
            if (ok) count++;
          }
          counts.add(count.toDouble());
        }
        return m == 1 ? V.num(counts[0]) : V.arr([counts.map(V.num).toList()]);
      case 'CEILING':
      case 'FLOOR':
        final sig = args.length > 1 ? num(val(1)) : 1.0;
        return map1(val(0), (x) {
          if (sig == 0) return const V.num(0);
          var q = num(x) / sig.abs();
          q = fn == 'CEILING'
              ? (q - 1e-12).ceilToDouble()
              : (q + 1e-12).floorToDouble();
          return V.num(q * sig.abs());
        });
      case 'SMALL':
        final vs = numsOf(0)..sort();
        final k = num(val(1)).toInt();
        if (!(k >= 1 && k <= vs.length)) throw EvalErr('#NUM!');
        return V.num(vs[k - 1]);
      case 'LARGE':
        final vs = numsOf(0)..sort((a, b) => b.compareTo(a));
        final k = num(val(1)).toInt();
        if (!(k >= 1 && k <= vs.length)) throw EvalErr('#NUM!');
        return V.num(vs[k - 1]);
      case 'SUBSTITUTE':
        final src = text(val(0));
        final old = text(val(1));
        final rep = text(val(2));
        if (args.length > 3) {
          final k = num(val(3)).toInt();
          final parts = src.split(old);
          if (k >= 1 && k < parts.length) {
            return V.str(
              parts.sublist(0, k).join(old) + rep + parts.sublist(k).join(old),
            );
          }
          return V.str(src);
        }
        return V.str(src.replaceAll(old, rep));
      case 'HYPERLINK':
        return V.str(args.length > 1 ? text(val(1)) : text(val(0)));
      case 'EXACT':
        return V.boolean(text(val(0)) == text(val(1)));
      case 'N':
        final v = val(0);
        if (v.k == VK.boolean) return V.num(v.b! ? 1 : 0);
        if (v.k == VK.num) return v;
        return const V.num(0);
      case 'MID':
        final src = text(val(0));
        final start = num(val(1)).toInt();
        final length = num(val(2)).toInt();
        final from = math.max<int>(0, start - 1);
        final to = from + math.max<int>(0, length);
        return V.str(
          src.substring(
            from > src.length ? src.length : from,
            to > src.length ? src.length : to,
          ),
        );
      case 'CHAR':
        return V.str(String.fromCharCode(num(val(0)).toInt()));
      case 'TRIM':
        return V.str(
          text(val(0))
              .split(RegExp(r'\s+'))
              .where((x) => x.isNotEmpty)
              .join(' '),
        );
      case 'UPPER':
        return V.str(text(val(0)).toUpperCase());
      case 'LOWER':
        return V.str(text(val(0)).toLowerCase());
      case 'RADIANS':
        return map1(val(0), (x) => V.num(num(x) * math.pi / 180));
      case 'DEGREES':
        return map1(val(0), (x) => V.num(num(x) * 180 / math.pi));
      case 'ASIN':
        return map1(val(0), (x) => V.num(math.asin(num(x))));
      case 'ACOS':
        return map1(val(0), (x) => V.num(math.acos(num(x))));
      case 'TAN':
        return map1(val(0), (x) => V.num(math.tan(num(x))));
      case 'EXP':
        return map1(val(0), (x) => V.num(math.exp(num(x))));
      case 'LN':
        return map1(val(0), (x) => V.num(math.log(num(x))));
      case 'LOG10':
        return map1(val(0), (x) => V.num(math.log(num(x)) / math.ln10));
      case 'SIGN':
        return map1(
          val(0),
          (x) => V.num(num(x) > 0 ? 1 : (num(x) < 0 ? -1 : 0)),
        );
      case 'ATAN':
        return V.num(math.atan(num(val(0))));
      case 'COUNT':
        var total = 0;
        for (var i = 0; i < args.length; i++) {
          total += numsOf(i).length;
        }
        return V.num(total.toDouble());
      case 'ROW':
      case 'COLUMN':
        if (args.isEmpty) {
          if (curRef == null) throw EvalErr('#VALUE!');
          final cr = colRow(curRef!);
          return V.num((fn == 'ROW' ? cr[1] : cr[0]).toDouble());
        }
        V? rng;
        try {
          rng = val(0);
        } on EvalErr {
          rng = null;
        }
        if (rng != null && rng.k == VK.range) {
          final a = colRow(rng.a!);
          final b = colRow(rng.bb!);
          final loR = math.min(a[1], b[1]), hiR = math.max(a[1], b[1]);
          final loC = math.min(a[0], b[0]), hiC = math.max(a[0], b[0]);
          if (fn == 'ROW') {
            return V.arr([
              for (var r = loR; r <= hiR; r++)
                [for (var c = loC; c <= hiC; c++) V.num(r.toDouble())],
            ]);
          }
          return V.arr([
            for (var r = loR; r <= hiR; r++)
              [for (var c = loC; c <= hiC; c++) V.num(c.toDouble())],
          ]);
        }
        final a = addr(args[0], sheetIn);
        final cr = colRow(a[1]);
        return V.num((fn == 'ROW' ? cr[1] : cr[0]).toDouble());
    }
    throw EvalErr('unhandled function $fn');
  }

  String _grouped(double v, int dec) {
    final parts = v.toStringAsFixed(dec).split('.');
    final digits = parts[0];
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return dec > 0 ? '$out.${parts[1]}' : out.toString();
  }
}
