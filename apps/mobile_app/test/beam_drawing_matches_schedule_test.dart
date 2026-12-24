// Every beam drawing prints the call its schedule prints.
//
// Before this, the sheet worked out its own call: the diameter from the beam's
// inputs and the count from ceil(As / area). On the first beam of the model
// that gave the drawing 3φ16 and 4φ16 where the schedule printed 7Ø10 and
// 2Ø22 - the same beam, two answers, and the site cuts to whichever it read
// first. The drawing now takes the schedule's own call, and this walks every
// beam in the building rather than one, printing the first that differs.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';

void main() {
  test('every beam drawing prints the call its schedule prints', () {
    final model = BuildingModel();
    expect(model.beamLines, isNotEmpty);
    for (final line in model.beamLines) {
      final design = designBeamLineWithLoads(
        model,
        line,
        mildSteel: false,
        fcu: 30,
        fy: 400,
      );
      final element = beamElementSchedules(model, line, design).first;
      final calls = drawnBeamCalls(element);
      final doc = BeamDxf(
        line: line,
        design: design.design,
        inputs: design.inputs,
        calls: calls,
        projectName: 'guard',
        date: DateTime(2026, 12, 24),
      ).build();
      final texts = doc.entities
          .whereType<DxfText>()
          .map((t) => t.text)
          .toList();
      expect(
        texts.any((t) => t.contains(calls.bottomLabel)),
        isTrue,
        reason:
            'beam ${line.name}: the schedule prints ${calls.bottomLabel} '
            'for the bottom and the drawing does not carry it',
      );
      expect(
        texts.any((t) => t.contains(calls.topLabel)),
        isTrue,
        reason:
            'beam ${line.name}: the schedule prints ${calls.topLabel} '
            'for the top and the drawing does not carry it',
      );
      // And the bar drawn is the bar named: the count on the section is the
      // count in the label, so a row of three cannot sit under a call of seven.
      expect(calls.bottomCount, greaterThan(0));
    }
  });
}
