// The workbook's value model.
//
// Every rule here is a rule the workbook itself depends on, and each one is
// easy to get quietly wrong: an empty cell is zero against a number and an
// empty string against text, text sorts above every number, text compares
// without regard to case, a boolean is a number in arithmetic, and ROUND is
// half away from zero. The build-side evaluator made the same decisions; a
// screen that showed a different number here would be a different design.

enum VK { num, str, boolean, empty, range, arr, err }

class V {
  const V.num(this.n)
    : k = VK.num,
      s = null,
      b = null,
      sheet = null,
      a = null,
      bb = null,
      rows = null,
      err = null;
  const V.str(this.s)
    : k = VK.str,
      n = null,
      b = null,
      sheet = null,
      a = null,
      bb = null,
      rows = null,
      err = null;
  const V.boolean(this.b)
    : k = VK.boolean,
      n = null,
      s = null,
      sheet = null,
      a = null,
      bb = null,
      rows = null,
      err = null;
  const V.empty()
    : k = VK.empty,
      n = null,
      s = null,
      b = null,
      sheet = null,
      a = null,
      bb = null,
      rows = null,
      err = null;
  const V.range(this.sheet, this.a, this.bb)
    : k = VK.range,
      n = null,
      s = null,
      b = null,
      rows = null,
      err = null;
  const V.arr(this.rows)
    : k = VK.arr,
      n = null,
      s = null,
      b = null,
      sheet = null,
      a = null,
      bb = null,
      err = null;
  const V.err(this.err)
    : k = VK.err,
      n = null,
      s = null,
      b = null,
      sheet = null,
      a = null,
      bb = null,
      rows = null;

  final VK k;
  final double? n;
  final String? s;
  final bool? b;
  final String? sheet;
  final String? a;
  final String? bb;
  final List<List<V>>? rows;
  final String? err;

  bool get isRange => k == VK.range;
  bool get isArr => k == VK.arr;
  bool get isErr => k == VK.err;
  @override
  String toString() => switch (k) {
    VK.num => '${n!}',
    VK.str => s!,
    VK.boolean => b! ? 'TRUE' : 'FALSE',
    VK.empty => '',
    VK.range => '$sheet!$a:$bb',
    VK.arr => rows.toString(),
    VK.err => err!,
  };
}

class EvalErr implements Exception {
  EvalErr(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Excel's number, or an error when the value cannot be one. A cached error
/// string propagates as the error it is, not as text.
double num(V v) {
  switch (v.k) {
    case VK.range:
      throw EvalErr('range used as scalar');
    case VK.boolean:
      return v.b! ? 1.0 : 0.0;
    case VK.num:
      return v.n!;
    case VK.empty:
      return 0.0;
    case VK.str:
      final s = v.s!;
      if (s.startsWith('#')) throw EvalErr(s);
      final d = double.tryParse(s);
      if (d == null) throw EvalErr('not a number: "$s"');
      return d;
    case VK.arr:
      throw EvalErr('array used as scalar');
    case VK.err:
      throw EvalErr(v.err!);
  }
}

String text(V v) {
  switch (v.k) {
    case VK.empty:
      return '';
    case VK.boolean:
      return v.b! ? 'TRUE' : 'FALSE';
    case VK.num:
      final d = v.n!;
      if (d.isFinite && d == d.roundToDouble()) return d.toInt().toString();
      return d.toString();
    case VK.range:
      throw EvalErr('range used as text');
    case VK.arr:
      throw EvalErr('array used as text');
    case VK.err:
      throw EvalErr(v.err!);
    default:
      return v.s!;
  }
}

bool truthy(V v) {
  switch (v.k) {
    case VK.boolean:
      return v.b!;
    case VK.num:
      return v.n! != 0;
    case VK.empty:
      return false;
    case VK.str:
      return v.s!.toUpperCase() == 'TRUE';
    default:
      return false;
  }
}

int typeRank(V v) => v.k == VK.str ? 1 : 0;

/// Text sorts above every number; an empty cell is zero against a number and
/// an empty string against text; text compares without regard to case.
List<Object> cmpVals(V a, V b) {
  var x = a;
  var y = b;
  if (x.k == VK.empty && y.k == VK.empty) return <Object>[0.0, 0.0];
  if (x.k == VK.empty) x = y.k == VK.str ? const V.str('') : const V.num(0);
  if (y.k == VK.empty) y = x.k == VK.str ? const V.str('') : const V.num(0);
  final rx = typeRank(x);
  final ry = typeRank(y);
  if (rx != ry) return <Object>[rx, ry];
  if (rx == 0) return <Object>[num(x), num(y)];
  return <Object>[text(x).toLowerCase(), text(y).toLowerCase()];
}

/// Excel's ROUND is half away from zero, so ROUND(0.5,0) is 1.
double roundHalfAway(double x, [int d = 0]) {
  final f = _pow10(d);
  final v = x * f;
  if (v >= 0) return (v + 0.5).floorToDouble() / f;
  return (v - 0.5).ceilToDouble() / f;
}

double _pow10(int d) {
  var f = 1.0;
  if (d >= 0) {
    for (var i = 0; i < d; i++) {
      f *= 10;
    }
  } else {
    for (var i = 0; i < -d; i++) {
      f /= 10;
    }
  }
  return f;
}

bool closeV(V a, V b, [double tol = 1e-9]) {
  final fa = a.k == VK.num ? a.n : double.tryParse(text(a).trim());
  final fb = b.k == VK.num ? b.n : double.tryParse(text(b).trim());
  if (fa == null || fb == null) return text(a).trim() == text(b).trim();
  final scale = [1.0, fa.abs(), fb.abs()].reduce((p, q) => p > q ? p : q);
  return (fa - fb).abs() <= tol * scale;
}

/// Criteria matching for SUMIF/COUNTIF/MATCH: ">=10", "<>x", "a*", or a value.
bool matches(V v, String critIn) {
  var crit = critIn.trim();
  if (crit.startsWith('"') && crit.endsWith('"') && crit.length > 1) {
    crit = crit.substring(1, crit.length - 1);
  }
  final m = RegExp(r'^(<=|>=|<>|<|>|=)(.*)$').firstMatch(crit);
  if (m != null) {
    final op = m.group(1)!;
    final rest = m.group(2)!;
    final target = double.tryParse(rest);
    if (target != null) {
      double x;
      try {
        x = num(v);
      } on EvalErr {
        return false;
      }
      return switch (op) {
        '=' => x == target,
        '<>' => x != target,
        '<' => x < target,
        '>' => x > target,
        '<=' => x <= target,
        _ => x >= target,
      };
    }
    final x = text(v);
    return switch (op) {
      '=' => x == rest,
      '<>' => x != rest,
      '<' => x.compareTo(rest) < 0,
      '>' => x.compareTo(rest) > 0,
      '<=' => x.compareTo(rest) <= 0,
      _ => x.compareTo(rest) >= 0,
    };
  }
  if (crit.contains('*') || crit.contains('?')) {
    final pat =
        '^${RegExp.escape(crit).replaceAll(r'\*', '.*').replaceAll(r'\?', '.')}\$';
    return RegExp(pat, caseSensitive: false).hasMatch(text(v));
  }
  final t = double.tryParse(crit);
  if (t != null) {
    try {
      return num(v) == t;
    } on EvalErr {
      return text(v) == crit;
    }
  }
  return text(v) == crit;
}
