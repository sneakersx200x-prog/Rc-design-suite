// Tokenizer for the workbook's formula language.
//
// This is a port of the tokenizer the build-side evaluator uses, and it is
// held to the same rule: a formula the build evaluates must tokenize the same
// way here. Anything this file cannot read raises, so a formula that parses
// in the build and not here shows up as a test failure rather than a silently
// missing number.
//
// One deliberate difference: whole-column and whole-row references ($AQ:$AQ,
// $7:$7) tokenize here and not in the build-side tokenizer. Four cells in
// Inputs (M845..M848) use them. They parse so the whole workbook parses, and
// evaluating one is an error the screen reports rather than a wrong number.

enum TokKind { ws, str, ref, name, num, op }

class Tok {
  const Tok(this.kind, this.text);
  final TokKind kind;
  final String text;
  @override
  String toString() => '${kind.name}:$text';
}

final RegExp _tok = RegExp(
  r'''(\s+)'''
  r'''|("(?:[^"]|"")*")'''
  r'''|((?:(?:'(?:[^']|'')+'|[A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)!)?(?:\$?[A-Z]{1,3}\$?\d+(?::\$?[A-Z]{1,3}\$?\d+)?|\$?[A-Z]{1,3}:\$?[A-Z]{1,3}|\$?\d+:\$?\d+))'''
  r'''|([A-Za-z_\u0600-\u06FF][\w\u0600-\u06FF\.]*)'''
  r'''|(\d+(?:\.\d*)?(?:[eE][+-]?\d+)?|\.\d+)'''
  r'''|(<=|>=|<>|[-+*/^&=<>%(),;:{}])''',
);

List<Tok> tokenize(String text) {
  final out = <Tok>[];
  var pos = 0;
  while (pos < text.length) {
    final m = _tok.matchAsPrefix(text, pos);
    if (m == null) {
      throw FormatException(
        'cannot tokenize at ${text.substring(pos, pos + 20 > text.length ? text.length : pos + 20)}',
      );
    }
    pos = m.end;
    final t = m.group(0)!;
    if (m.group(1) != null) continue; // whitespace
    if (m.group(2) != null) {
      out.add(Tok(TokKind.str, t));
    } else if (m.group(3) != null) {
      out.add(Tok(TokKind.ref, t));
    } else if (m.group(4) != null) {
      out.add(Tok(TokKind.name, t));
    } else if (m.group(5) != null) {
      out.add(Tok(TokKind.num, t));
    } else {
      out.add(Tok(TokKind.op, t));
    }
  }
  return out;
}
