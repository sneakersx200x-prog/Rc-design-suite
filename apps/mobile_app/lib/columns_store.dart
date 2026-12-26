// The columns placed on the plan, in the project file.
//
// A column he places with his finger is a column of the building, so it is kept
// where the walls are kept: in the project, as its own rows. It is not a second
// copy of the grid - the grid still places its own columns - and the two are
// read together by the model, so a column that exists only on the drawing is a
// column that exists nowhere.
//
// One row in, one row out, for the same reason as the walls: more than one
// screen writes this key, and a screen that saves a whole list it read earlier
// writes over the other writer's row. An id taken from a drawing's own counter
// replaces the column that already has that name - see the id trap at the top
// of walls_store.dart, which applies here word for word.

import 'dart:convert';

import 'app_state.dart';

/// A column placed on the plan: its name, and where it stands in metres.
class ColumnInput {
  const ColumnInput({
    required this.id,
    required this.x,
    required this.y,
    this.level,
  });

  final String id;
  final double x, y;

  /// The storey this column is on, 0 for the lowest, or null on an older row.
  final int? level;
}

/// The columns placed on the plan, or null when the project has none.
///
/// Null is not an empty list: it is "the drawing has placed no column", and the
/// model keeps the grid's own columns in that case rather than an empty set.
List<ColumnInput>? projectColumns() {
  final raw = AppState.instance.text('columns', 'list', '');
  if (raw.trim().isEmpty) return null;
  try {
    final list = jsonDecode(raw);
    if (list is! List || list.isEmpty) return null;
    return [
      for (final e in list)
        if (e is Map && e['x'] is num && e['y'] is num)
          ColumnInput(
            id: '${e['id'] ?? ''}',
            x: (e['x'] as num).toDouble(),
            y: (e['y'] as num).toDouble(),
            level: (e['lvl'] as num?)?.toInt(),
          ),
    ];
  } catch (_) {
    return null;
  }
}

/// The next column name: C1, C2 ... counted from the names the project holds.
/// The drawing's own ids are the drawing's; a row's name comes from here at the
/// moment of the write, so a drawn column can never take the name of a column
/// somebody placed before it.
String nextColumnId() {
  var highest = 0;
  for (final c in projectColumns() ?? const <ColumnInput>[]) {
    final m = RegExp(r'^C(\d+)$').firstMatch(c.id);
    if (m == null) continue;
    final n = int.tryParse(m.group(1)!) ?? 0;
    if (n > highest) highest = n;
  }
  return 'C${highest + 1}';
}

/// Writes one column: the row with this name replaces the one already there,
/// and a column with a new name is added at the end.
void saveColumnRow(ColumnInput column) {
  final held = projectColumns() ?? const <ColumnInput>[];
  final out = <ColumnInput>[];
  var replaced = false;
  for (final c in held) {
    if (c.id == column.id) {
      out.add(column);
      replaced = true;
    } else {
      out.add(c);
    }
  }
  if (!replaced) out.add(column);
  _writeColumns(out);
}

/// Takes one column out, by name. A name the project does not hold is not an
/// error: the column is already gone.
void deleteColumnRow(String id) {
  final held = projectColumns() ?? const <ColumnInput>[];
  _writeColumns([
    for (final c in held)
      if (c.id != id) c,
  ]);
}

/// The one writer of columns/list.
void _writeColumns(List<ColumnInput> columns) {
  AppState.instance.touch(
    'columns',
    'list',
    jsonEncode([
      for (final c in columns)
        {'id': c.id, 'x': c.x, 'y': c.y, if (c.level != null) 'lvl': c.level},
    ]),
  );
}
