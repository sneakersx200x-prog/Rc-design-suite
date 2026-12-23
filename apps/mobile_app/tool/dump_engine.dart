// Dumps what the aggregate engine returns, for review of the numbers before the
// screen is built. This is engine output, not a screen.
import 'dart:convert';

import '../lib/aggregate_engine.dart';
import '../lib/cover_inputs.dart' show AggregateType, CoverInputs;

void main() {
  // The condition the app opens on, and the floor جدول ٤-١٣ prints for the
  // project's fcu and the bar actually used.
  const exposure = kDefaultExposureCondition;
  const barMm = 16.0;
  const fcu = 30.0;
  const exposureClass = 2;
  final floor = codeCover(
    exposure: exposureClass,
    fcu: fcu,
    largestBarMm: barMm,
  );

  final out = <Map<String, dynamic>>[];
  for (final member in [
    AggregateMember.slab,
    AggregateMember.beam,
    AggregateMember.column,
    AggregateMember.footing,
    AggregateMember.wall,
  ]) {
    for (final d in [20.0, 30.0]) {
      final r = computeAggregate(
        AggregateInputs(
          nominalMaxMm: d,
          kind: AggregateType.carbonate,
          member: member,
          smallestFormworkMm: member == AggregateMember.column ? 250 : 300,
          slabThicknessMm: member == AggregateMember.slab ? 140 : 0,
          clearSpacingMm: 30,
          largestBarMm: barMm,
        ),
      );
      final covers = const CoverInputs();
      final fire = switch (member) {
        AggregateMember.slab => covers.slab.fireMinimumMm,
        AggregateMember.beam => covers.beam.fireMinimumMm,
        AggregateMember.column => covers.column.fireMinimumMm,
        _ => 0.0,
      };
      final g = coverGoverns(
        fireMm: fire,
        durabilityMm: exposure.coverMm,
        absoluteMinMm: floor.tableMm,
        largestBarMm: barMm,
      );
      out.add({
        'member': member.labelAr,
        'D': d,
        'state': r.stateWordAr,
        'spacingReq': r.checks.firstWhere((c) => c.id == 'spacing').limitMm,
        'governing': r.governingLimitMm,
        'fireTable': r.fire.table,
        'firePage': r.fire.page,
        'fireState': r.fire.state.name,
        'fireApplies': r.fire.applies,
        'cover': g.requiredMm,
        'coverBy': g.governing,
        'coverLine': g.line,
        'contributors': [
          for (final c in g.contributors)
            '${c.what} ${c.mm.toStringAsFixed(0)} — ${c.source}',
        ],
        'exposureLabel': exposure.labelAr,
        'exposureCover': exposure.coverMm,
        'exposureTable': ExposureCondition.table,
        'exposurePage': ExposureCondition.page,
        'exposureConfirmed': kExposureCoverConfirmed,
        'exposureClass': exposureClass,
        'fcu': fcu,
        'colDim': member == AggregateMember.column
            ? columnDimensionCheck(
                leastMm: 250,
                kind: AggregateType.carbonate,
                fireHours: 2,
              ).requiredMm
            : 0,
        'colPass': member == AggregateMember.column
            ? columnDimensionCheck(
                leastMm: 250,
                kind: AggregateType.carbonate,
                fireHours: 2,
              ).pass
            : true,
      });
    }
  }
  print(jsonEncode(out));
}
