import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

// A guard, not an eye. Every sheet the module draws is checked for the two
// things a reader sees at once and a test can measure:
//
//   1. two texts whose boxes intersect, and
//   2. a text whose box sits across a line that is not its own leader.
//
// The width of a text is estimated from its length and height: the DXF text
// style is a fixed-width stroke font (txt.shx), so the estimate is close, and
// the guard is deliberately strict - a false failure costs one layout change, a
// missed one costs a drawing a man cannot read.

class _Text {
  _Text(this.text, this.x, this.y, this.height, this.rotation, this.layer,
      this.align);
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
    final l = switch (align) { 1 => x - w / 2, 2 => x - w, _ => x };
    return (l: l, b: y, r: l + w, t: y + h);
  }
}

class _Line {
  _Line(this.x1, this.y1, this.x2, this.y2, this.layer);
  final double x1, y1, x2, y2;
  final String layer;
}

List<(int, String)> _pairs(String text) {
  final lines = text.split('\n');
  final out = <(int, String)>[];
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final code = int.tryParse(lines[i].trim());
    if (code == null) continue;
    out.add((code, lines[i + 1]));
  }
  return out;
}

({List<_Text> texts, List<_Line> lines}) _read(String dxf) {
  final p = _pairs(dxf);
  final texts = <_Text>[];
  final lines = <_Line>[];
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
      texts.add(_Text(s, x, y, h, rot, layer, align));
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
      lines.add(_Line(x1, y1, x2, y2, layer));
    }
  }
  return (texts: texts, lines: lines);
}

bool _boxesIntersect(
  ({double l, double b, double r, double t}) a,
  ({double l, double b, double r, double t}) b,
) => a.l < b.r && b.l < a.r && a.b < b.t && b.b < a.t;

/// A text with no margin at all: the guard is meant to catch a number printed
/// through another number, so the boxes are compared as they are.
void main() {
  final dir = Directory('/tmp/astruct-dxf');
  test('no two texts on any sheet overlap', () {
    if (!dir.existsSync()) {
      // The element tests write the sheets; run them first.
      return;
    }
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dxf'))
        .toList();
    expect(files, isNotEmpty, reason: 'the element tests wrote the sheets');

    final problems = <String>[];
    for (final f in files) {
      final doc = _read(f.readAsStringSync());
      for (var i = 0; i < doc.texts.length; i++) {
        for (var j = i + 1; j < doc.texts.length; j++) {
          final a = doc.texts[i], b = doc.texts[j];
          if (_boxesIntersect(a.box, b.box)) {
            problems.add(
              '${f.uri.pathSegments.last}: "${a.text}" at (${a.x.round()},${a.y.round()}) '
              'overlaps "${b.text}" at (${b.x.round()},${b.y.round()})',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no text sits across a line that is not its own leader', () {
    if (!dir.existsSync()) return;
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dxf'))
        .toList();
    final problems = <String>[];
    for (final f in files) {
      final doc = _read(f.readAsStringSync());
      for (final t in doc.texts) {
        final box = t.box;
        final cx = (box.l + box.r) / 2, cy = (box.b + box.t) / 2;
        for (final ln in doc.lines) {
          // Ignore the line if either end is inside the box: that is a leader
          // arriving at the text, which is how a leader is drawn.
          bool inside(double x, double y) =>
              x > box.l && x < box.r && y > box.b && y < box.t;
          if (inside(ln.x1, ln.y1) || inside(ln.x2, ln.y2)) continue;
          if (ln.layer == 'DIMS') continue; // extension lines belong to dims
          if (_crosses(ln, box, cx, cy)) {
            problems.add(
              '${f.uri.pathSegments.last}: "${t.text}" at (${t.x.round()},${t.y.round()}) '
              'is crossed by a ${ln.layer} line',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

/// True when the segment passes through the box without ending in it.
bool _crosses(_Line ln, ({double l, double b, double r, double t}) box, double cx, double cy) {
  // Sample the segment: a segment that enters the box has a sample inside it.
  const steps = 60;
  var inside = 0;
  for (var k = 1; k < steps; k++) {
    final f = k / steps;
    final x = ln.x1 + (ln.x2 - ln.x1) * f;
    final y = ln.y1 + (ln.y2 - ln.y1) * f;
    if (x > box.l && x < box.r && y > box.b && y < box.t) inside++;
  }
  // A line that merely grazes a corner is not a crossed-out text.
  return inside >= 2;
}
