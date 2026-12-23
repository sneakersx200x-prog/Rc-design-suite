// Dumps what the aggregate engine returns, for review of the numbers before the
// screen is built. This is engine output, not a screen.
import 'dart:convert';
import '../lib/aggregate_engine.dart';
import '../lib/cover_inputs.dart' show AggregateType, CoverInputs;

void main() {
  final out = <Map<String, dynamic>>[];
  for (final member in [AggregateMember.slab, AggregateMember.beam, AggregateMember.column, AggregateMember.footing, AggregateMember.wall]) {
    for (final d in [20.0, 30.0]) {
      final r = computeAggregate(AggregateInputs(
        nominalMaxMm: d,
        kind: AggregateType.carbonate,
        member: member,
        smallestFormworkMm: member == AggregateMember.column ? 250 : 300,
        slabThicknessMm: member == AggregateMember.slab ? 140 : 0,
        clearSpacingMm: 30,
        largestBarMm: 16,
      ));
      final covers = const CoverInputs();
      final fire = switch (member) {
        AggregateMember.slab => covers.slab.fireMinimumMm,
        AggregateMember.beam => covers.beam.fireMinimumMm,
        AggregateMember.column => covers.column.fireMinimumMm,
        _ => 0.0,
      };
      final g = coverGoverns(fireMm: fire, durabilityMm: 25, absoluteMinMm: 0, largestBarMm: 16);
      out.add({
        'member': member.labelAr,
        'D': d,
        'state': r.stateWordAr,
        'spacingReq': r.checks.firstWhere((c) => c.id == 'spacing').limitMm,
        'governing': r.governingLimitMm,
        'fireTable': r.fire.table,
        'firePage': r.fire.page,
        'fireState': r.fire.state.name,
        'cover': g.requiredMm,
        'coverBy': g.governing,
        'colDim': member == AggregateMember.column
            ? columnDimensionCheck(leastMm: 250, kind: AggregateType.carbonate, fireHours: 2).requiredMm
            : 0,
        'colPass': member == AggregateMember.column
            ? columnDimensionCheck(leastMm: 250, kind: AggregateType.carbonate, fireHours: 2).pass
            : true,
      });
    }
  }
  print(jsonEncode(out));
}
