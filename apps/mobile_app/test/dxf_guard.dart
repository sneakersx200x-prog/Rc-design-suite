// The checks a DXF has to pass before it is called readable, in one place so
// both guards run the same code: the one that builds every sheet itself, and
// the one that builds the project's real set.
//
// These are geometry and file-structure checks, not opinions. A text box that
// overlaps another is a label nobody can read; a text crossed by a bar is a
// dimension that points at nothing; a duplicate handle is a file AutoCAD
// repairs on open, and the repair can drop what it could not place.

import 'dart:math' as math;

class DxfText {
  DxfText(
    this.text,
    this.x,
    this.y,
    this.height,
    this.rotation,
    this.layer,
    this.align,
  );
  final String text;
  final double x, y, height, rotation;
  final String layer;

  /// The DXF horizontal alignment: 0 left, 1 centre, 2 right. A right-aligned
  /// text occupies the space to the left of its point, and a guard that forgets
  /// that reports overlaps that are not there.
  final int align;

  double get width => text.length * height * 0.62;

  /// The box, axis-aligned, in the drawing's own coordinates. A rotated text's
  /// box is its rotated corners' bounding box, which is the area it occupies.
  ({double l, double b, double r, double t}) get box {
    final rad = rotation * math.pi / 180;
    final cos = math.cos(rad).abs(), sin = math.sin(rad).abs();
    final w = width * cos + height * sin;
    final h = width * sin + height * cos;
    final l = switch (align) {
      1 => x - w / 2,
      2 => x - w,
      _ => x,
    };
    return (l: l, b: y, r: l + w, t: y + h);
  }
}

class DxfLine {
  DxfLine(this.x1, this.y1, this.x2, this.y2, this.layer);
  final double x1, y1, x2, y2;
  final String layer;
}

List<(int, String)> dxfPairs(String text) {
  final lines = text.split('\n');
  final out = <(int, String)>[];
  // A group code line is a number; a value line need not be. Stepping two at a
  // time misaligns the whole file at the first empty value, so a line that is
  // not a code moves the reader forward by one instead.
  var i = 0;
  while (i + 1 < lines.length) {
    final code = int.tryParse(lines[i].trim());
    if (code == null) {
      i++;
      continue;
    }
    out.add((code, lines[i + 1]));
    i += 2;
  }
  return out;
}

({List<DxfText> texts, List<DxfLine> lines}) readDxf(String dxf) {
  final p = dxfPairs(dxf);
  final texts = <DxfText>[];
  final lines = <DxfLine>[];
  for (var i = 0; i < p.length; i++) {
    if (p[i].$1 != 0) continue;
    final type = p[i].$2;
    if (type == 'TEXT') {
      double x = 0, y = 0, h = 0, rot = 0;
      var s = '';
      var layer = '';
      var align = 0;
      for (var j = i + 1; j < p.length && !(p[j].$1 == 0); j++) {
        final c = p[j].$1, v = p[j].$2;
        if (c == 10) x = double.tryParse(v) ?? x;
        if (c == 20) y = double.tryParse(v) ?? y;
        if (c == 40) h = double.tryParse(v) ?? h;
        if (c == 50) rot = double.tryParse(v) ?? rot;
        if (c == 1) s = v;
        if (c == 8) layer = v;
        if (c == 72) align = int.tryParse(v.trim()) ?? 0;
      }
      texts.add(DxfText(s, x, y, h, rot, layer, align));
    }
    if (type == 'LINE') {
      double x1 = 0, y1 = 0, x2 = 0, y2 = 0;
      var layer = '';
      for (var j = i + 1; j < p.length && !(p[j].$1 == 0); j++) {
        final c = p[j].$1, v = p[j].$2;
        if (c == 10) x1 = double.tryParse(v) ?? x1;
        if (c == 20) y1 = double.tryParse(v) ?? y1;
        if (c == 11) x2 = double.tryParse(v) ?? x2;
        if (c == 21) y2 = double.tryParse(v) ?? y2;
        if (c == 8) layer = v;
      }
      lines.add(DxfLine(x1, y1, x2, y2, layer));
    }
  }
  return (texts: texts, lines: lines);
}

/// True when the segment passes through the box without ending in it.
bool crossesLine(DxfLine ln, ({double l, double b, double r, double t}) box) {
  const steps = 60;
  var inside = 0;
  for (var k = 1; k < steps; k++) {
    final f = k / steps;
    final x = ln.x1 + (ln.x2 - ln.x1) * f;
    final y = ln.y1 + (ln.y2 - ln.y1) * f;
    if (x > box.l && x < box.r && y > box.b && y < box.t) inside++;
  }
  return inside >= 2;
}

bool boxesIntersect(
  ({double l, double b, double r, double t}) a,
  ({double l, double b, double r, double t}) b,
) => a.l < b.r && b.l < a.r && a.b < b.t && b.b < a.t;

/// Every problem this drawing has: overlapping texts, texts crossed by a line
/// that is not their leader, and handles used twice. Empty means it passed.
List<String> sheetProblems(String dxf, {String name = 'sheet'}) {
  final problems = <String>[];
  final doc = readDxf(dxf);

  for (var i = 0; i < doc.texts.length; i++) {
    for (var j = i + 1; j < doc.texts.length; j++) {
      final a = doc.texts[i], b = doc.texts[j];
      if (boxesIntersect(a.box, b.box)) {
        problems.add(
          '$name: "${a.text}" at (${a.x.round()},${a.y.round()}) '
          'overlaps "${b.text}" at (${b.x.round()},${b.y.round()})',
        );
      }
    }
  }

  for (final t in doc.texts) {
    final box = t.box;
    for (final ln in doc.lines) {
      bool inside(double x, double y) =>
          x > box.l && x < box.r && y > box.b && y < box.t;
      if (inside(ln.x1, ln.y1) || inside(ln.x2, ln.y2)) continue;
      if (ln.layer == 'DIMS') continue;
      if (crossesLine(ln, box)) {
        problems.add(
          '$name: "${t.text}" at (${t.x.round()},${t.y.round()}) '
          'is crossed by a ${ln.layer} line',
        );
      }
    }
  }

  final handles = [
    for (final e in dxfPairs(dxf))
      if (e.$1 == 5 || e.$1 == 105) e.$2,
  ];
  final seen = <String>{};
  for (final h in handles) {
    if (!seen.add(h)) problems.add('$name: handle $h is used twice');
  }
  if (handles.isEmpty) problems.add('$name: no handles at all');

  return problems;
}
