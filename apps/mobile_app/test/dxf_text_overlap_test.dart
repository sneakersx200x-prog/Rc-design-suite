import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/dxf_set.dart';
import 'package:astruct/dxf/pile_cap_dxf.dart';
import 'package:astruct/dxf/slab_dxf.dart';
import 'package:astruct/dxf/wall_dxf.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'fixtures/his_project.dart';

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

/// The sheets, built here and not read from another test's output: a guard
/// that only checks what some earlier test happened to leave on disk passes
/// without checking anything when that test runs last.
Map<String, String> _sheets() {
  final model = hisProject().model;
  final out = <String, String>{};

  final columns = SectionsPdfReport(
    projectName: 'Guard',
    revision: 'A',
    date: DateTime(2026, 12, 23),
    isDemo: true,
    columns: convergeColumns(model).design,
    schedule: scheduleForModel(model),
    footings: footingsForModel(model),
    walls: designWalls(demoWalls, demoWallConfig),
    slabMarkCount: 0,
  );
  for (var i = 0; i < 2; i++) {
    final g = columns.columns.groups[i];
    out['column-${g.code}'] = ColumnDxf.fromGroup(
      group: g,
      config: columns.columns.config,
      projectName: 'Guard',
      date: DateTime(2026, 12, 23),
    ).build().toDxf();
  }

  final line = model.beamLines.first;
  final beam = designBeamLineWithLoads(model, line);
  out['beam-${line.name}'] = BeamDxf(
    line: line,
    design: beam.design,
    inputs: beam.inputs,
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  final footings = footingsForModel(model);
  out['footing-${footings.results.first.code}'] = FootingDxf(
    footing: footings.results.first,
    config: footings.config,
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  out['pilecap-PC1'] = PileCapDxf(
    design: PileCapDesign(PileCapInput.sampleCap()),
    name: 'PC1',
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  out['slab-S1'] = SlabDxf(
    design: designTwoWaySolid(
      shortSpan: 4.75,
      longSpan: 5.25,
      wuKnm2: 12.5,
      wDeadKnm2: 7.5,
      wLiveKnm2: 2.0,
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
    ),
    coverMm: 20,
    panel: 'S1',
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  final walls = designWalls(demoWalls, demoWallConfig);
  out['wall-${walls.first.input.id}'] = WallDxf(
    wall: walls.first,
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  // The set is a sheet too, and the newest one: it goes through the same guard.
  final set = DxfSet(projectName: 'Guard');
  for (final g in columns.columns.groups.take(2)) {
    set.add(
      'Column ${g.code}',
      ColumnDxf.fromGroup(
        group: g,
        config: columns.columns.config,
        projectName: 'Guard',
        date: DateTime(2026, 12, 23),
      ).build(),
    );
  }
  set.add(
    'Beam ${line.name}',
    BeamDxf(
      line: line,
      design: beam.design,
      inputs: beam.inputs,
      projectName: 'Guard',
      date: DateTime(2026, 12, 23),
    ).build(),
  );
  out['set'] = set.build(date: DateTime(2026, 12, 23)).toDxf();


  return out;
}

/// A text with no margin at all: the guard is meant to catch a number printed
/// through another number, so the boxes are compared as they are.
void main() {
  final sheets = _sheets();

  test('every sheet was built', () {
    expect(sheets.keys, hasLength(8));
    for (final e in sheets.entries) {
      expect(e.value, contains('EOF'), reason: '${e.key} is a whole file');
    }
  });

  test('no two texts on any sheet overlap', () {
    final problems = <String>[];
    for (final e in sheets.entries) {
      final doc = _read(e.value);
      for (var i = 0; i < doc.texts.length; i++) {
        for (var j = i + 1; j < doc.texts.length; j++) {
          final a = doc.texts[i], b = doc.texts[j];
          if (_boxesIntersect(a.box, b.box)) {
            problems.add(
              '${e.key}: "${a.text}" at (${a.x.round()},${a.y.round()}) '
              'overlaps "${b.text}" at (${b.x.round()},${b.y.round()})',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no text sits across a line that is not its own leader', () {
    final problems = <String>[];
    for (final e in sheets.entries) {
      final doc = _read(e.value);
      for (final t in doc.texts) {
        final box = t.box;
        for (final ln in doc.lines) {
          bool inside(double x, double y) =>
              x > box.l && x < box.r && y > box.b && y < box.t;
          if (inside(ln.x1, ln.y1) || inside(ln.x2, ln.y2)) continue;
          if (ln.layer == 'DIMS') continue;
          if (_crosses(ln, box)) {
            problems.add(
              '${e.key}: "${t.text}" at (${t.x.round()},${t.y.round()}) '
              'is crossed by a ${ln.layer} line',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
  test('every handle in every sheet is unique', () {
    // A duplicate handle is a file AutoCAD repairs on open, and the repair can
    // drop what it could not place. The set exposed exactly this.
    for (final e in sheets.entries) {
      final p = _pairs(e.value);
      final handles = [
        for (final e in p)
          if (e.$1 == 5 || e.$1 == 105) e.$2,
      ];
      final seen = <String>{};
      for (final h in handles) {
        expect(
          seen.add(h),
          isTrue,
          reason: '${e.key}: handle $h is used twice',
        );
      }
      expect(handles, isNotEmpty, reason: '${e.key} has handles');
    }
  });

  test('a sheet with forty dimensions keeps forty unique blocks', () {
    // The defect the set exposed only appears past sixteen dimensions, so the
    // guard builds a sheet that is well past it.
    final doc = DxfDocument(title: 'forty dimensions');
    doc.layer('DIMS', 4);
    for (var i = 0; i < 40; i++) {
      doc.dimension(
        a: DxfPoint(i * 600.0, 0),
        b: DxfPoint(i * 600.0 + 500, 0),
        axis: DxfDimAxis.x,
        lineAtMm: -400,
        layer: 'DIMS',
      );
    }
    final text = doc.toDxf();
    final p = _pairs(text);
    final handles = [
      for (final e in p)
        if (e.$1 == 5 || e.$1 == 105) e.$2,
    ];
    expect(handles.toSet(), hasLength(handles.length), reason: 'all unique');
    expect(
      text.split('\n').where((l) => l == 'DIMENSION').length,
      40,
      reason: 'forty dimensions are written',
    );
    // Every block the dimensions name is defined.
    for (var i = 1; i <= 40; i++) {
      expect(text.contains('*D$i'), isTrue, reason: '*D$i exists');
    }
  });

}

/// True when the segment passes through the box without ending in it.
bool _crosses(_Line ln, ({double l, double b, double r, double t}) box) {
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
