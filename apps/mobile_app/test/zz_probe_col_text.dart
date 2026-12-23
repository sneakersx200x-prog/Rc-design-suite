import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'fixtures/his_project.dart';

void main() {
  test('probe', () {
    final model = hisProject().model;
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
    final g = columns.columns.groups[0];
    final doc = ColumnDxf.fromGroup(
      group: g,
      config: columns.columns.config,
      projectName: 'Guard',
      date: DateTime(2026, 12, 23),
    ).build();
    for (final t in doc.entities) {
      if (t is DxfText && t.at.y > -500 && t.at.y < 700 && t.at.x > -200 && t.at.x < 800) {
        print('TEXT "${t.text}" at (${t.at.x.round()},${t.at.y.round()}) '
            'h=${t.heightMm.round()} align=${t.align}');
      }
    }
    for (final e in doc.entities) {
      if (e is DxfLine && e.layer == DxfLayers.concrete) {
        print('LINE concrete (${e.a.x.round()},${e.a.y.round()})-'
            '(${e.b.x.round()},${e.b.y.round()})');
      }
    }
  });
}
