import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/combined_footing_dxf.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/dxf_set.dart';
import 'package:astruct/dxf/pile_cap_dxf.dart';
import 'package:astruct/dxf/slab_dxf.dart';
import 'package:astruct/dxf/stair_dxf.dart';
import 'package:astruct/dxf/wall_dxf.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

import 'dxf_guard.dart';
import 'engine_fixtures.dart';
import 'fixtures/his_project.dart';

import 'package:astruct/report/doc_l10n.dart';

/// The sheets, built here and not read from another test's output: a guard
/// that only checks what some earlier test happened to leave on disk passes
/// without checking anything when that test runs last.
Map<String, String> _sheets() {
  final model = hisProject().model;
  final out = <String, String>{};

  final columns = SectionsPdfReport(
    lang: DocLang.english,
    projectName: 'Guard',
    revision: 'A',
    date: DateTime(2026, 12, 23),
    isDemo: true,
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design,
    schedule: scheduleForModel(model),
    footings: footingsForModel(model, config: sampleFootingsConfig),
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
  // His book's own grades (Inputs C27 and C28: fcu 30, fy 400). The engine no
  // longer stands 30/400 in for a project that has not entered them, so a
  // caller that does not name them gets no design back at all.
  final beam = designBeamLineWithLoads(model, line, fcu: 30, fy: 400)!;
  out['beam-${line.name}'] = BeamDxf(
    line: line,
    design: beam.design,
    inputs: beam.inputs,
    calls: drawnBeamCalls(beamElementSchedules(model, line, beam).first),
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  final footings = footingsForModel(model, config: sampleFootingsConfig);
  out['footing-${footings.results.first.code}'] = FootingDxf(
    footing: footings.results.first,
    config: footings.config,
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  out['pilecap-PC1'] = PileCapDxf(
    design: PileCapDesign.tryFrom(PileCapInput.sampleCap())!,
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
    )!,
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
      calls: drawnBeamCalls(beamElementSchedules(model, line, beam).first),
      projectName: 'Guard',
      date: DateTime(2026, 12, 23),
    ).build(),
  );
  // The stair, from the engine the stairs screen uses: its default input is
  // his sheet's own case, so the sheet is checked on the numbers a man reads.
  const stair = StairInput(fy: 400, fcu: 25, coverMm: 20);
  out['stair'] = StairDxf(
    input: stair,
    design: StairEngine.run(stair),
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  out['combined footing'] = CombinedFootingDxf(
    design: CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!,
    projectName: 'Guard',
    date: DateTime(2026, 12, 23),
  ).build().toDxf();

  out['set'] = set.build(date: DateTime(2026, 12, 23)).toDxf();

  return out;
}

/// A text with no margin at all: the guard is meant to catch a number printed
/// through another number, so the boxes are compared as they are.
void main() {
  // His project carries his grid and his loads but the grades are the project's
  // and the app has no fallback for them: the beam sheet designs nothing
  // without f_cu and f_y, and `designBeamLineWithLoads` comes back null.
  installFixtureProject();
  // Every test, not only the first: tearDown clears the project, so a one-time
  // install at the top of main leaves the second test designing on nothing.
  setUp(installFixtureProject);
  tearDown(clearFixtureProject);

  final sheets = _sheets();

  test('every sheet was built', () {
    expect(sheets.keys, hasLength(10));
    for (final e in sheets.entries) {
      expect(e.value, contains('EOF'), reason: '${e.key} is a whole file');
    }
  });

  test('no two texts on any sheet overlap', () {
    final problems = <String>[];
    for (final e in sheets.entries) {
      final doc = readDxf(e.value);
      for (var i = 0; i < doc.texts.length; i++) {
        for (var j = i + 1; j < doc.texts.length; j++) {
          final a = doc.texts[i], b = doc.texts[j];
          if (boxesIntersect(a.box, b.box)) {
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
      final doc = readDxf(e.value);
      for (final t in doc.texts) {
        final box = t.box;
        for (final ln in doc.lines) {
          bool inside(double x, double y) =>
              x > box.l && x < box.r && y > box.b && y < box.t;
          if (inside(ln.x1, ln.y1) || inside(ln.x2, ln.y2)) continue;
          if (ln.layer == 'DIMS') continue;
          if (crossesLine(ln, box)) {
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
      final p = dxfPairs(e.value);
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
    final p = dxfPairs(text);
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
