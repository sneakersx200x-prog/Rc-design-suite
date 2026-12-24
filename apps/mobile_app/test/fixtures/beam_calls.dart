// The call for a beam that was designed on its own, with no building around it.
//
// The production path takes the call from the bar schedule, which needs a
// BuildingModel and a BeamLine. A test that designs a three-span line by hand
// has neither, so it builds the two rows here with the same chooser the
// schedule uses - chooseBars - rather than with a second rule. What it must not
// do is work out a call by another formula: that is how the sheet came to print
// 3 phi 16 for a beam the schedule priced at 7Ø10.
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_design.dart';

DrawnCalls drawnBeamCallsForDesign(
  BeamDesign d,
  BeamDesignInputs inputs, {
  double spanM = 5,
}) {
  final bottom = chooseBars(
    widthMm: 250,
    coverMm: 25,
    nominalMaxAggMm: 20,
    requiredMm2: d.asPosMm2,
    lengthM: spanM,
    position: 'bottom',
    mark: 'T-B1',
  );
  final top = chooseBars(
    widthMm: 250,
    coverMm: 25,
    nominalMaxAggMm: 20,
    requiredMm2: d.asNegMm2 > d.asMinMm2 ? d.asNegMm2 : d.asMinMm2,
    lengthM: spanM,
    position: 'top over the support',
    mark: 'T-T1',
  );
  return drawnBeamCalls(
    ElementSchedule(
      code: 'T',
      kind: 'Beam',
      basis: 'per span',
      rows: [
        if (bottom.count > 0)
          BarScheduleRow(
            mark: 'T-B1',
            role: 'bottom',
            diameterMm: bottom.diameterMm,
            cutMm: spanM * 1000,
            count: bottom.count,
            shape: ScheduleShape.straight,
          ),
        if (top.count > 0)
          BarScheduleRow(
            mark: 'T-T1',
            role: 'top over the support',
            diameterMm: top.diameterMm,
            cutMm: spanM * 1000,
            count: top.count,
            shape: ScheduleShape.straight,
          ),
      ],
    ),
  );
}
