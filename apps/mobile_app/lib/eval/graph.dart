// The workbook as the app holds it: one line per cell, streamed in.
//
// The file is generated from the reference workbook by the build job. A screen
// asks for the sheets it reads and nothing else, because the whole workbook is
// 660k cells and a phone does not need them in memory at once.

import 'dart:convert';
import 'dart:io';

import 'value.dart';

class Cell {
  const Cell(this.formula, this.cached);
  final String? formula;
  final V cached;
  bool get isFormula => formula != null && formula!.isNotEmpty;
}

class Workbook {
  Workbook(this.sheets, this.names, {this.storedOnly = false});

  final Map<String, Map<String, Cell>> sheets;
  final Map<String, String> names;

  /// True when the workbook came from the user's own file. Such a workbook is
  /// read and never calculated: a cell answers with the value the file stored,
  /// and a cell with no stored value answers empty. Nothing in the app may
  /// decide what one of his formulas means.
  final bool storedOnly;
  Map<String, String>? _namesLc;

  Map<String, Cell> sheet(String name) => sheets[name] ?? const {};

  String? nameTarget(String upper) {
    final direct = names[upper];
    if (direct != null) return direct;
    final lower = _namesLc ??= {
      for (final e in names.entries) e.key.toLowerCase(): e.value,
    };
    return lower[upper.toLowerCase()];
  }

  static Future<Workbook> fromStream(
    Stream<List<int>> gz, {
    Set<String>? only,
  }) async {
    final sheets = <String, Map<String, Cell>>{};
    final names = <String, String>{};
    var section = '';
    String? current;
    final lines = gz
        .transform(gzip.decoder)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (line.startsWith('#')) {
        final t = line.indexOf('\t');
        section = t < 0 ? line.substring(1) : line.substring(1, t);
        if (section == 'sheet' && t > 0) {
          current = line.substring(t + 1);
        }
        continue;
      }
      if (section == 'names') {
        final t = line.indexOf('\t');
        if (t > 0) names[line.substring(0, t)] = line.substring(t + 1);
        continue;
      }
      if (section != 'sheet' || current == null) continue;
      if (only != null && !only.contains(current)) continue;
      final p1 = line.indexOf('\t');
      if (p1 < 0) continue;
      final p2 = line.indexOf('\t', p1 + 1);
      if (p2 < 0) continue;
      final ref = line.substring(0, p1);
      final formula = line.substring(p1 + 1, p2);
      final rawValue = line.substring(p2 + 1);
      V v = const V.empty();
      if (rawValue.isNotEmpty) {
        final decoded = jsonDecode(rawValue);
        if (decoded is double) {
          v = V.num(decoded);
        } else if (decoded is int) {
          v = V.num(decoded.toDouble());
        } else if (decoded is String) {
          v = V.str(decoded);
        } else if (decoded is bool) {
          v = V.boolean(decoded);
        }
      }
      (sheets[current] ??= <String, Cell>{})[ref] = Cell(formula, v);
    }
    return Workbook(sheets, names);
  }

  static Future<Workbook> load(String path, {Set<String>? only}) =>
      fromStream(File(path).openRead(), only: only);
}
