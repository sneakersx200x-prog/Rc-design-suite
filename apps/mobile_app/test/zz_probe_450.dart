import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wall_engine.dart';
import 'fixtures/his_project.dart';

void main() {
  test('probe', () {
    final model = hisProject().model;
    final footings = footingsForModel(model);
    final f = footings.results.first;
    final foot = FootingDxf(
      footing: f, config: footings.config, projectName: 'Guard',
      date: DateTime(2026, 12, 23), isDemo: true,
    ).build();
    print('--- footing ${f.code} texts equal to 450 ---');
    for (final t in foot.entities.whereType<DxfText>()) {
      if (t.text.trim() == '450') {
        print('FOOT "${t.text}" at (${t.at.x.round()},${t.at.y.round()}) h=${t.heightMm.round()}');
      }
    }
    final columns = SectionsPdfReport(
      projectName: 'Guard', revision: 'A', date: DateTime(2026, 12, 23), isDemo: true,
      columns: convergeColumns(model).design,
      schedule: scheduleForModel(model), footings: footingsForModel(model),
      walls: designWalls(demoWalls, demoWallConfig), slabMarkCount: 0,
    );
    final g = columns.columns.groups.first;
    final col = ColumnDxf.fromGroup(
      group: g, config: columns.columns.config, projectName: 'Guard',
      date: DateTime(2026, 12, 23),
    ).build();
    print('--- column ${g.code} texts equal to 450 ---');
    for (final t in col.entities.whereType<DxfText>()) {
      if (t.text.trim() == '450') {
        print('COL "${t.text}" at (${t.at.x.round()},${t.at.y.round()}) h=${t.heightMm.round()}');
      }
    }
    print('FOOT extent ${foot.extent}');
    print('COL extent ${col.extent}');
  });
}
