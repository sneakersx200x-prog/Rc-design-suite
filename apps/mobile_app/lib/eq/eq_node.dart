// One equation, as parts, before anything draws it.
//
// The guides store a law the way the page prints it: a numerator over a
// denominator, a symbol with its subscript, a root over what it covers. Keeping
// that shape in the data means the app can draw a real fraction bar and the
// report can draw the same one, instead of two readers parsing "a / b" and
// disagreeing about what is inside the denominator.
//
// The grammar is closed. Five kinds, and num, den, of and items each hold a node
// or a list of nodes, so a fraction inside a numerator stays a fraction.
//
//   {"k":"text","v":"..."}
//   {"k":"sym","v":"f","sub":"cu","sup":"2"}      sub and sup optional
//   {"k":"frac","num":<node>,"den":<node>}
//   {"k":"sqrt","of":<node>}
//   {"k":"seq","items":[<node>,...]}
//
// This file is pure Dart on purpose: the engines and the guides must not need
// Flutter, and a test can check the parts without a screen.
library;

sealed class EqNode {
  const EqNode();

  /// Reads one node. A list is read as a sequence, so "num": [...] and
  /// "num": {...} both work and a caller does not have to know which the file
  /// wrote.
  static EqNode parse(Object? json) {
    if (json is List) {
      return EqSeq([for (final item in json) parse(item)]);
    }
    if (json is! Map) {
      throw FormatException('equation node is not a map or a list: $json');
    }
    final node = _bare(json);
    final ref = json['ref'];
    final page = json['page'];
    if (ref == null && page == null) return node;
    return EqCited(node, ref: '${ref ?? ''}', page: '${page ?? ''}');
  }

  static EqNode _bare(Map json) {
    final k = json['k'];
    switch (k) {
      case 'text':
        return EqText('${json['v'] ?? ''}');
      case 'sym':
        final sub = json['sub'];
        final sup = json['sup'];
        return EqSym(
          '${json['v'] ?? ''}',
          sub: sub == null ? null : '$sub',
          sup: sup == null ? null : '$sup',
        );
      case 'frac':
        return EqFrac(parse(json['num']), parse(json['den']));
      case 'sqrt':
        return EqSqrt(parse(json['of']));
      case 'seq':
        final items = json['items'];
        return EqSeq(
          items is List
              ? [for (final item in items) parse(item)]
              : [parse(items)],
        );
      default:
        throw FormatException('unknown equation kind: $k');
    }
  }

  /// The same equation on one line, for a log, a test, or a place that has no
  /// room to draw it. Never used where the reader is meant to read the law.
  String get plain;
}

/// A law with the clause and page it was read from. The guides attach a citation
/// to each law, and a step that carries two laws from two pages must not print
/// one citation for both.
class EqCited extends EqNode {
  const EqCited(this.node, {this.ref = '', this.page = ''});
  final EqNode node;
  final String ref, page;
  @override
  String get plain => node.plain;
}

class EqText extends EqNode {
  const EqText(this.v);
  final String v;
  @override
  String get plain => v;
}

class EqSym extends EqNode {
  const EqSym(this.v, {this.sub, this.sup});
  final String v;
  final String? sub;
  final String? sup;
  @override
  String get plain =>
      '$v${sub == null ? '' : '_$sub'}${sup == null ? '' : '^$sup'}';
}

class EqFrac extends EqNode {
  const EqFrac(this.num, this.den);
  final EqNode num, den;
  @override
  String get plain => '(${num.plain})/(${den.plain})';
}

class EqSqrt extends EqNode {
  const EqSqrt(this.of);
  final EqNode of;
  @override
  String get plain => 'sqrt(${of.plain})';
}

/// A line break inside one formula, so a law printed on two lines stays two
/// lines. It carries nothing of its own.
class EqBrk extends EqNode {
  const EqBrk();

  @override
  String get plain => '\n';

  @override
  bool operator ==(Object other) => other is EqBrk;

  @override
  int get hashCode => 0x62726B;
}

class EqSeq extends EqNode {
  const EqSeq(this.items);
  final List<EqNode> items;
  @override
  String get plain => items.map((e) => e.plain).join();
}

/// An equation as the guide stores it: the parts, the clause and the page it
/// was read from, and the id it is cited by.
class EqRef {
  const EqRef({required this.node, this.ref = '', this.page = ''});

  final EqNode node;

  /// The clause the law is printed under, verbatim from the page.
  final String ref;
  final String page;

  /// Reads the guide's "eq" value, which is either a bare node or an object
  /// carrying the node with its citation.
  static EqRef? parse(Object? json) {
    if (json == null) return null;
    if (json is Map && json.containsKey('k')) {
      return EqRef(node: EqNode.parse(json));
    }
    if (json is Map) {
      final node = json['node'] ?? json['eq'];
      if (node == null) return null;
      return EqRef(
        node: EqNode.parse(node),
        ref: '${json['ref'] ?? ''}',
        page: '${json['page'] ?? ''}',
      );
    }
    return EqRef(node: EqNode.parse(json));
  }
}
