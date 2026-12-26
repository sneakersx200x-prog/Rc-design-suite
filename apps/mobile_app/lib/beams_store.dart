// The members drawn on the plan, in the project file.
//
// A beam drawn with the finger is a member of the building, and it is kept as
// its own row beside the walls: the grid's beams are generated from the spans,
// and these are not. That is the whole point of them - the grid cannot describe
// a member that runs between two columns that are not on the same line, and a
// column off the grid cannot be reached by a member the grid invents.
//
// One row in, one row out, for the same reason as the walls: more than one
// screen writes this key, and a screen that saves a whole list it read earlier
// writes over the other writer's row.

import 'dart:convert';
import 'dart:math' as math;

import 'app_state.dart';

/// A member drawn on the plan: its name and the run it makes, in metres.
class BeamInput {
  const BeamInput({
    required this.id,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    this.widthMm,
    this.level,
  });

  final String id;
  final double x0, y0, x1, y1;

  /// The width the member was drawn at, in millimetres, or null on a row
  /// written before a drawing could carry one. A member that says 300 and is
  /// designed at the project's 250 is a drawing that lies about its own line.
  final double? widthMm;

  /// The storey this member is on, 0 for the lowest, or null on a row written
  /// before the drawing could say.
  final int? level;

  double get lengthM => math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2));
}

/// The members drawn on the plan, or null when it has none.
List<BeamInput>? projectBeams() {
  final raw = AppState.instance.text('beams', 'list', '');
  if (raw.trim().isEmpty) return null;
  try {
    final list = jsonDecode(raw);
    if (list is! List || list.isEmpty) return null;
    return [
      for (final e in list)
        if (e is Map &&
            e['x0'] is num &&
            e['y0'] is num &&
            e['x1'] is num &&
            e['y1'] is num)
          BeamInput(
            widthMm: (e['b'] as num?)?.toDouble(),
            level: (e['lvl'] as num?)?.toInt(),
            id: '${e['id'] ?? ''}',
            x0: (e['x0'] as num).toDouble(),
            y0: (e['y0'] as num).toDouble(),
            x1: (e['x1'] as num).toDouble(),
            y1: (e['y1'] as num).toDouble(),
          ),
    ];
  } catch (_) {
    return null;
  }
}

/// The next member name: D1, D2 ... counted from the names the project holds.
/// One counter for the list: two screens counting their own is how two members
/// are both handed D3, and then one of them is written over.
String nextBeamId() {
  var most = 0;
  for (final b in projectBeams() ?? const <BeamInput>[]) {
    final n = int.tryParse(b.id.replaceFirst(RegExp('^D'), ''));
    if (n != null && n > most) most = n;
  }
  return 'D${most + 1}';
}

/// Writes one member: the row with this name replaces the one already there,
/// and a member with a new name is added at the end.
void saveBeamRow(BeamInput beam) {
  final held = projectBeams() ?? const <BeamInput>[];
  final out = <BeamInput>[];
  var replaced = false;
  for (final b in held) {
    if (b.id == beam.id) {
      out.add(beam);
      replaced = true;
    } else {
      out.add(b);
    }
  }
  if (!replaced) out.add(beam);
  _writeBeams(out);
}

/// Takes one member out, by name.
void deleteBeamRow(String id) {
  final held = projectBeams() ?? const <BeamInput>[];
  _writeBeams([
    for (final b in held)
      if (b.id != id) b,
  ]);
}

/// The one writer of beams/list.
void _writeBeams(List<BeamInput> beams) {
  AppState.instance.touch(
    'beams',
    'list',
    jsonEncode([
      for (final b in beams)
        {
          'id': b.id,
          'x0': b.x0,
          'y0': b.y0,
          'x1': b.x1,
          'y1': b.y1,
          if (b.widthMm != null) 'b': b.widthMm,
          if (b.level != null) 'lvl': b.level,
        },
    ]),
  );
}
