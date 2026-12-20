// Diagnostic probe for the evaluator: what a cell computes and why it failed.
//
//   dart run tool/eval_probe.dart <graph.tsv.gz> <sheet> <cell>
//   dart run tool/eval_probe.dart <graph.tsv.gz> <sheet> --errors

// A diagnostic tool: printing is what it does.
// ignore_for_file: avoid_print


import 'package:rc_design_suite_app/eval/evaluator.dart';
import 'package:rc_design_suite_app/eval/graph.dart';
import 'package:rc_design_suite_app/eval/parser.dart';
import 'package:rc_design_suite_app/eval/value.dart';

Future<void> main(List<String> args) async {
  final wb = await Workbook.load(args[0]);
  final sheet = args[1];
  if (args.length > 2 && args[2] == '--errors') {
    final ev = Evaluator(wb, sheet);
    final counts = <String, int>{};
    for (final e in wb.sheet(sheet).entries) {
      if (!e.value.isFormula) continue;
      try {
        final v = ev.cell(sheet, e.key);
        if (v.k == VK.err) counts.update(v.err!, (c) => c + 1, ifAbsent: () => 1);
      } on EvalErr catch (err) {
        final msg = err.message.replaceAll(RegExp(r'\d+'), 'N');
        counts.update(msg, (c) => c + 1, ifAbsent: () => 1);
      }
    }
    final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sorted.take(25)) {
      print("${e.value}\t${e.key}");
    }
    return;
  }
  if (args[2] == '--sheets') {
    for (final e in wb.sheets.entries) {
      print('${e.key}\t${e.value.length}');
    }
    return;
  }
  if (args[2] == '--expr') {
    final ev = Evaluator(wb, sheet);
    final node = parseFormula(args[3]);
    try {
      print('${ev.eval(node, sheet)}');
    } on EvalErr catch (err) {
      print('raised: ${err.message}');
    }
    return;
  }
  final ref = args[2];
  final c = wb.sheet(sheet)[ref];
  print('$ref: ${c?.formula}');
  print('cached: ${c?.cached}');
  final ev = Evaluator(wb, sheet);
  try {
    print('computed: ${ev.cell(sheet, ref)}');
  } on EvalErr catch (err, st) {
    print('raised: ${err.message}');
    print(st.toString().split('\n').take(8).join('\n'));
  }
}
