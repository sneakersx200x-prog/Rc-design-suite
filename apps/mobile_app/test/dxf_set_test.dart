import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/dxf_set.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'fixtures/his_project.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/doc_l10n.dart';

// The set: the same drawings the element modules make, on one sheet, each in its
// own cell with its own name, and nothing cropped.
void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  test('the set carries every drawing, in its own cell', () {
    final model = hisProject().model;
    final columns = SectionsPdfReport(
      lang: DocLang.english,
      projectName: 'Set',
      revision: 'A',
      date: DateTime(2026, 12, 23),
      isDemo: true,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(fcu: 30, fy: 400),
      ).design,
      schedule: scheduleForModel(model),
      footings: footingsForModel(model),
      walls: designWalls(demoWalls, demoWallConfig),
      slabMarkCount: 0,
    );

    final set = DxfSet(projectName: 'Test project');
    var n = 0;
    for (final g in columns.columns.groups.take(3)) {
      set.add(
        'Column ${g.code}',
        ColumnDxf.fromGroup(
          group: g,
          config: columns.columns.config,
          projectName: 'Test project',
          date: DateTime(2026, 12, 23),
        ).build(),
      );
      n++;
    }
    final line = model.beamLines.first;
    final beam = designBeamLineWithLoads(model, line)!;
    set.add(
      'Beam ${line.name}',
      BeamDxf(
        line: line,
        design: beam.design,
        inputs: beam.inputs,
        calls: drawnBeamCalls(beamElementSchedules(model, line, beam).first),
        projectName: 'Test project',
        date: DateTime(2026, 12, 23),
      ).build(),
    );
    n++;
    final footings = footingsForModel(model, config: sampleFootingsConfig);
    set.add(
      'Footing ${footings.results.first.code}',
      FootingDxf(
        footing: footings.results.first,
        config: footings.config,
        projectName: 'Test project',
        date: DateTime(2026, 12, 23),
      ).build(),
    );
    n++;

    final doc = set.build(date: DateTime(2026, 12, 23));
    final text = doc.toDxf();

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/set.dxf').writeAsStringSync(text);

    // Every member is named on the sheet, and the count is on the strip.
    expect(text.contains('$n drawings'), isTrue);
    // The index is the first sheet of the set and it lists every drawing by
    // number, so a man turns to sheet 4 instead of hunting for it.
    expect(text, contains('SHEET INDEX'));
    for (var i = 0; i < set.members.length; i++) {
      expect(
        text,
        contains('${i + 1}.   ${set.members[i].name}'),
        reason: 'the index lists ${set.members[i].name} as ${i + 1}',
      );
    }
    for (final m in set.members) {
      expect(text.contains(m.name), isTrue, reason: '${m.name} is named');
    }
    // One frame per cell plus the strip.
    expect(
      text.split('\n').where((l) => l == 'LWPOLYLINE').length,
      greaterThanOrEqualTo(n),
    );
  });
}
