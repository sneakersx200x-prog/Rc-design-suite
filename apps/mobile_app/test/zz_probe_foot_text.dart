import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/footing_engine.dart';
import 'fixtures/his_project.dart';

void main() {
  test('probe', () {
    final model = hisProject().model;
    final footings = footingsForModel(model);
    final f = footings.results.first;
    final doc = FootingDxf(
      footing: f,
      config: footings.config,
      projectName: 'Guard',
      date: DateTime(2026, 12, 23),
      isDemo: true,
    ).build();
    final texts = doc.entities.whereType<DxfText>().toList()
      ..sort((a, b) => a.at.y.compareTo(b.at.y));
    for (final t in texts.take(6)) {
      print('LOW "${t.text}" at (${t.at.x.round()},${t.at.y.round()}) h=${t.heightMm.round()} align=${t.align}');
    }
    final lines = doc.entities.whereType<DxfLine>().toList();
    var minY = double.infinity;
    for (final l in lines) {
      if (l.a.y < minY) minY = l.a.y;
      if (l.b.y < minY) minY = l.b.y;
    }
    print('GEOMETRY MIN Y = ${minY.round()}');
  });
}
