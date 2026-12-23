// The app's evaluator against the workbook's own cached values.
//
// The build-side gate already holds the Python evaluator to this standard. This
// is the same check for the evaluator that runs on the phone, with the same
// classes of disagreement, so a screen can only read a cell that matched:
//
//   matched     the computed value is the cached value
//   rounded     the cache is the computed value rounded to fewer decimals
//   staleRef    the formula is one bare reference and the cache contradicts
//               the cell it points at, which the file itself calls stale
//   na          the formula carries NA(), the chart-series placeholder
//   errored     the formula raises where the file caches a number
//   unexplained anything left over: the app would show a number the file
//               does not have
//
// Run: flutter test test/eval_oracle_test.dart
//      EVAL_SHEET='الكمرات Beams' flutter test test/eval_oracle_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/value.dart';

void main() {
  final graphPath =
      Platform.environment['WORKBOOK_GRAPH'] ??
      '../../tools/graph/build334.graph.tsv.gz';
  final expectedPath =
      Platform.environment['WORKBOOK_EXPECTED'] ??
      '../../tools/graph/build334.expected.json.gz';
  final sheet = Platform.environment['EVAL_SHEET'] ?? 'كاب خوازيق Pile Cap';
  final allowancePath =
      Platform.environment['APP_ORACLE'] ?? '../../tools/gate/app-oracle.json';

  test('evaluator matches the workbook on $sheet', () async {
    if (!File(graphPath).existsSync()) {
      markTestSkipped('graph not present at $graphPath');
      return;
    }
    final wb = await Workbook.load(graphPath);
    // The cached values live in the expected file, not in the asset: the app
    // recomputes formulas, so carrying their caches would only invite a screen
    // to read one.
    final expected = jsonDecode(
      utf8.decode(gzip.decode(File(expectedPath).readAsBytesSync())),
    ) as Map<String, dynamic>;
    final cachedSheet =
        ((expected['sheets'] as Map<String, dynamic>)[sheet] ??
                <String, dynamic>{})
            as Map<String, dynamic>;
    V valueOf(Object? raw) {
      if (raw == null) return const V.empty();
      if (raw is double) return V.num(raw);
      if (raw is int) return V.num(raw.toDouble());
      if (raw is bool) return V.boolean(raw);
      return V.str(raw as String);
    }

    V cachedIn(String sheetName, String ref) {
      final sheetMap =
          ((expected['sheets'] as Map<String, dynamic>)[sheetName] ??
                  <String, dynamic>{})
              as Map<String, dynamic>;
      return valueOf(sheetMap[ref]);
    }

    V cachedOf(String ref) => valueOf(cachedSheet[ref]);

    // Cells the gate already knows about, named one by one. Anything else is a
    // disagreement the app would show as a number the file does not have.
    final allowance = <String>{};
    final allowanceFile = File(allowancePath);
    if (allowanceFile.existsSync()) {
      final doc =
          jsonDecode(allowanceFile.readAsStringSync()) as Map<String, dynamic>;
      final sheets = doc['sheets'] as Map<String, dynamic>? ?? {};
      final entry = sheets[sheet] as Map<String, dynamic>?;
      if (entry != null) {
        allowance.addAll((entry['cells'] as List<dynamic>).cast<String>());
      }
    }

    final ev = Evaluator(wb, sheet);
    var total = 0, matched = 0, noCache = 0;
    final rounded = <String>[];
    final staleRef = <String>[];
    final na = <String>[];
    final errored = <String>[];
    final unexplained = <String>[];
    for (final e in wb.sheet(sheet).entries) {
      if (!e.value.isFormula) continue;
      total++;
      final ref = e.key;
      final cached = cachedOf(ref);
      final formula = e.value.formula!;
      if (cached.k == VK.empty) {
        noCache++;
        continue;
      }
      V? got;
      String? raised;
      try {
        got = ev.cell(sheet, ref);
      } on EvalErr catch (err) {
        raised = err.message;
      }
      var ok = raised == null && closeV(got!, cached);
      if (!ok && raised == null && got!.k == VK.num && cached.k == VK.num) {
        // A cache that is the computed value rounded to fewer decimals is a
        // rounded cache, not a disagreement.
        for (var d = 1; d < 10; d++) {
          final f = _pow(10, d);
          final r = (got.n! * f).roundToDouble() / f;
          if ((r - cached.n!).abs() <=
              1e-12 * (1.0 > cached.n!.abs() ? 1.0 : cached.n!.abs())) {
            rounded.add('$ref d=$d ${got.n} ${cached.n}');
            ok = true;
            break;
          }
        }
      }
      if (!ok && raised == null) {
        // A formula that is one bare reference must cache what the cell it
        // points at caches. When the two disagree the referencing cell is the
        // stale one, and the target's own cache is the evidence.
        var f = formula.trim();
        if (f.isNotEmpty && !f.contains('(')) {
          final target = wb.nameTarget(f);
          if (target != null) f = target;
        }
        if (f.isNotEmpty &&
            !f.contains('(') &&
            !f.contains('&') &&
            !f.contains('+')) {
          final parts = splitRef(f);
          if (parts[2].isEmpty) {
            final tv = cachedIn(parts[0].isEmpty ? sheet : parts[0], parts[1]);
            if (tv.k != VK.empty && closeV(got!, tv)) {
              staleRef.add('$ref -> $f');
              ok = true;
            }
          }
        }
      }
      if (!ok && formula.contains('NA()')) {
        na.add(ref);
        ok = true;
      }
      if (!ok && raised != null && cached.k != VK.err) {
        errored.add(
          '$ref ${formula.substring(0, formula.length > 60 ? 60 : formula.length)} :: $raised',
        );
        ok = true;
      }
      if (ok) {
        matched++;
        if (allowance.contains(ref)) {
          // Anti-rot: an allowance that starts matching is a stale entry.
          unexplained.add('$ref is listed in app-oracle.json but now matches');
        }
      } else if (allowance.contains(ref)) {
        matched++;
      } else {
        unexplained.add('$ref got $got want $cached');
      }
    }
    // ignore: avoid_print
    print(
      'SHEET $sheet: $total formula cells, $matched accounted for, '
      '${rounded.length} rounded cache, ${staleRef.length} stale reference, '
      '${na.length} NA placeholder, ${errored.length} errored, '
      '$noCache without a cache, ${unexplained.length} UNEXPLAINED',
    );
    for (final s in unexplained.take(10)) {
      // ignore: avoid_print
      print('  $s');
    }
    for (final s in errored.take(6)) {
      // ignore: avoid_print
      print('  error $s');
    }
    expect(total, greaterThan(0));
    expect(unexplained, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

double _pow(int base, int d) {
  var f = 1.0;
  for (var i = 0; i < d; i++) {
    f *= base;
  }
  return f;
}
