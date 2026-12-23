// Pratt parser for the workbook's formula language.
//
// Node shapes mirror the build-side evaluator exactly, because the two have to
// agree on precedence and on what counts as a call, a name or a reference.

import 'token.dart';

enum NodeKind { num, str, ref, name, call, array, neg, bin }

class Node {
  Node.num(double v)
    : kind = NodeKind.num,
      value = v,
      name = '',
      op = '',
      kids = const [],
      rows = const [];
  Node.str(String v)
    : kind = NodeKind.str,
      value = v,
      name = '',
      op = '',
      kids = const [],
      rows = const [];
  Node.ref(this.name)
    : kind = NodeKind.ref,
      value = null,
      op = '',
      kids = const [],
      rows = const [];
  Node.refName(this.name)
    : kind = NodeKind.name,
      value = null,
      op = '',
      kids = const [],
      rows = const [];
  Node.call(this.name, this.kids)
    : kind = NodeKind.call,
      value = null,
      op = '',
      rows = const [];
  Node.array(this.rows)
    : kind = NodeKind.array,
      value = null,
      name = '',
      op = '',
      kids = const [];
  Node.neg(this.kids)
    : kind = NodeKind.neg,
      value = null,
      name = '',
      op = '',
      rows = const [];
  Node.bin(this.op, this.kids)
    : kind = NodeKind.bin,
      value = null,
      name = '',
      rows = const [];

  final NodeKind kind;
  final Object? value;
  final String name;
  final String op;
  final List<Node> kids;
  final List<List<Node>> rows;
}

class ParseError implements Exception {
  ParseError(this.message);
  final String message;
  @override
  String toString() => 'ParseError: $message';
}

const Map<String, int> _bp = {
  '=': 1,
  '<>': 1,
  '<': 1,
  '>': 1,
  '<=': 1,
  '>=': 1,
  '&': 2,
  '+': 3,
  '-': 3,
  '*': 4,
  '/': 4,
  '^': 5,
  ':': 6,
};

class Parser {
  Parser(this.t);
  final List<Tok> t;
  int i = 0;

  Tok? peek() => i < t.length ? t[i] : null;
  Tok? next() => i < t.length ? t[i++] : null;

  Node parse() {
    final node = expr(0);
    if (i != t.length) throw ParseError('trailing tokens at $i');
    return node;
  }

  Node expr(int minBp) {
    final first = next();
    if (first == null) throw ParseError('unexpected end');
    Node left;
    if (first.kind == TokKind.op && first.text == '-') {
      left = Node.neg([expr(6)]);
    } else if (first.kind == TokKind.op && first.text == '+') {
      left = expr(6);
    } else if (first.kind == TokKind.num) {
      left = Node.num(double.parse(first.text));
    } else if (first.kind == TokKind.str) {
      left = Node.str(
        first.text.substring(1, first.text.length - 1).replaceAll('""', '"'),
      );
    } else if (first.kind == TokKind.ref) {
      left = Node.ref(first.text);
    } else if (first.kind == TokKind.name) {
      if (peek()?.text == '(') {
        next();
        final args = <Node>[];
        if (peek()?.text != ')') {
          while (true) {
            args.add(expr(0));
            if (peek()?.text == ',') {
              next();
              continue;
            }
            break;
          }
        }
        if (peek()?.text != ')') throw ParseError('expected )');
        next();
        left = Node.call(first.text.toUpperCase(), args);
      } else {
        left = Node.refName(first.text.toUpperCase());
      }
    } else if (first.kind == TokKind.op && first.text == '{') {
      final rows = <List<Node>>[<Node>[]];
      if (peek()?.text != '}') {
        while (true) {
          rows.last.add(expr(0));
          final p = peek()?.text;
          if (p == ',') {
            next();
            continue;
          }
          if (p == ';') {
            next();
            rows.add(<Node>[]);
            continue;
          }
          break;
        }
      }
      if (next()?.text != '}') throw ParseError('expected }');
      left = Node.array(rows);
    } else if (first.kind == TokKind.op && first.text == '(') {
      left = expr(0);
      if (next()?.text != ')') throw ParseError('expected )');
    } else {
      throw ParseError('unexpected ${first.kind.name} ${first.text}');
    }
    while (true) {
      final p = peek();
      if (p == null || p.kind != TokKind.op) break;
      final bp = _bp[p.text];
      if (bp == null || bp < minBp) break;
      next();
      final right = expr(bp + 1);
      left = Node.bin(p.text, [left, right]);
    }
    return left;
  }
}

final Map<String, Node> _cache = {};

/// Parse without keeping the tree. The whole-workbook check parses 610k
/// formulas and must not hold them all in memory.
Node parseFormulaUncached(String text) {
  final body = text.startsWith('=') ? text.substring(1) : text;
  return Parser(tokenize(body)).parse();
}

/// Parse with a cache, for the handful of formulas a screen evaluates.
Node parseFormula(String text) {
  final cached = _cache[text];
  if (cached != null) return cached;
  final node = parseFormulaUncached(text);
  _cache[text] = node;
  return node;
}
