import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/footing_engine.dart';

import 'fixtures/his_project.dart';

// The service chain printed, column by column and footing by footing, on his
// own building.
//
// The numbers are printed rather than asserted because there is no reference
// for them: no sheet cell carries a service column load, and the point of the
// chain is that the number did not exist before. What is asserted is what the
// chain has to be true of, whatever the numbers come out as:
//
//   - the service axial is below the factored one, and never equal to it: a
//     ratio of exactly 1.0 means a factor went missing, not that the two agree;
//   - the ratio sits between 1/liveFactor and 1/deadFactor;
//   - every footing carries a psKN, and it is the column's own;
//   - the footings whose crack check can now run are counted, so a refusal that
//     moved from "no service load" to the next missing input is visible as a
//     number and not as a shrug.

// His grades: f_cu 30 (Inputs C27), f_y 400 (Inputs C28). Without them the
// design returns no location and this file prints an empty table.
const _grades = ColumnsConfig(fcu: 30, fy: 400);
const _footings = FootingsConfig(fcu: 30, fy: 400);

void main() {
  final model = hisProject().model;

  test('the service chain, printed for his building', () {
    final design = modelColumnDesign(model, _grades);
    final lm = model.loads;

    final rows = <String>[];
    for (final loc in design.locations) {
      if (!loc.active) continue;
      final s = loc.serviceReactionKN;
      rows.add(
        'C${loc.id}  '
        'service ${s == null ? 'none' : s.toStringAsFixed(2)} kN  '
        'factored ${loc.reactionKN.toStringAsFixed(2)} kN  '
        'ratio ${s == null ? '-' : (s / loc.reactionKN).toStringAsFixed(4)}',
      );
    }
    // ignore: avoid_print
    print('column  service  factored  ratio (deadFactor ${lm.deadFactor}, '
        'liveFactor ${lm.liveFactor})');
    for (final r in rows) {
      // ignore: avoid_print
      print(r);
    }

    for (final loc in design.locations) {
      if (!loc.active) continue;
      final s = loc.serviceReactionKN;
      expect(s, isNotNull, reason: 'C${loc.id} carries no service axial');
      final ratio = s! / loc.reactionKN;
      expect(
        ratio,
        lessThan(1.0),
        reason: 'C${loc.id}: the service axial is not below the factored one',
      );
      expect(
        (ratio - 1.0).abs(),
        greaterThan(1e-6),
        reason:
            'C${loc.id}: the ratio is 1.0, which means a load factor is '
            'missing from the factored side or present in the service side',
      );
      expect(ratio, greaterThan(1 / lm.liveFactor * 0.9));
      expect(ratio, lessThan(1 / lm.deadFactor * 1.1));
    }
  });

  test('the footings, and how many crack checks the chain unlocked', () {
    final design = modelColumnDesign(model, _grades);
    final footings = footingsForModel(model, config: _footings);
    if (footings.results.isEmpty) {
      // His fixture carries no soil report and no founding depth, so the
      // footing design refuses by name. The refusal is printed, not swallowed:
      // an empty table that says nothing reads as a table with nothing wrong.
      // ignore: avoid_print
      print('footings: no design - ${footings.refusal}');
      expect(footings.refusal, isNotNull);
      return;
    }
    final byCode = {for (final r in footings.results) r.code: r};
    final groundByCode = {
      for (final rows in design.byLocation)
        if (rows.isNotEmpty) rows.first.code: rows.first,
    };

    // ignore: avoid_print
    print('footing  psKN  puKN  psKN/puKN  fromChain  crack');
    var fromChain = 0;
    var crackComputed = 0;
    var crackRefused = 0;
    final refusals = <String, int>{};
    for (final f in footings.results) {
      final g = groundByCode[f.code];
      final ps = g?.servicePuKN;
      // ignore: avoid_print
      print(
        '${f.code}  '
        '${ps == null ? 'none' : ps.toStringAsFixed(2)}  '
        '${f.puKN.toStringAsFixed(2)}  '
        '${ps == null ? '-' : (ps / f.puKN).toStringAsFixed(4)}  '
        '${f.serviceFromChain}  '
        '${f.crackLine.startsWith('REVIEW') ? 'not checked' : 'computed'}',
      );
      if (f.serviceFromChain) fromChain++;
      if (f.crackLine.startsWith('REVIEW')) {
        crackRefused++;
        final key = f.crackLine.split('.').first;
        refusals[key] = (refusals[key] ?? 0) + 1;
      } else {
        crackComputed++;
      }
      expect(ps, isNotNull, reason: '${f.code}: no service axial in the chain');
      expect(ps!, lessThan(f.puKN));
      expect(byCode[f.code], isNotNull);
    }
    // ignore: avoid_print
    print(
      'footings ${footings.results.length}: service from the chain $fromChain, '
      'crack computed $crackComputed, crack refused $crackRefused',
    );
    for (final e in refusals.entries) {
      // ignore: avoid_print
      print('  refused: ${e.value} x $e.key');
    }
    expect(fromChain, footings.results.length);
  });
}
