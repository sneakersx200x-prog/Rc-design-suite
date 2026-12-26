// The project's walls: the rows the walls screen designs, in the project file.
//
// Kept out of the screen so the drawing reads the same list the screen writes:
// a second reader would be a second truth about where the walls are.
//
// THE ID TRAP, read this before writing a wall from a drawing. A wall's id is
// its name, and the row with the same id is REPLACED. A drawing that numbers
// its own lines W1, W2 ... and saves them as they are will therefore replace
// W1 - a wall somebody designed - with a line drawn on a sheet, and the steel
// that belonged to W1 goes with it. The loss is invisible: the plan looks
// right and the schedule is short. So an id is taken from THIS list at the
// moment of the write (the next free number), never from the drawing's own
// counter, and walls are written one row at a time through saveWallRow and
// deleteWallRow - never as a list read earlier, which would also drop every
// row the other writer added since.

import 'dart:convert';

import 'app_state.dart';
import 'wall_engine.dart';

/// The project's walls, read from its own store: walls/list, one object per wall
/// with the sheet's own keys. Anything unreadable is treated as no walls rather
/// than as an empty wall, so a broken file cannot look like a design.
List<WallInput>? projectWalls() {
  final raw = AppState.instance.text('walls', 'list', '');
  if (raw.trim().isEmpty || raw == '') return null;
  try {
    final list = jsonDecode(raw);
    if (list is! List || list.isEmpty) return null;
    return [
      for (final e in list)
        if (e is Map)
          WallInput(
            level: (e['lvl'] as num?)?.toInt(),
            id: '${e['id'] ?? ''}',
            x0: (e['x0'] as num?)?.toDouble(),
            y0: (e['y0'] as num?)?.toDouble(),
            x1: (e['x1'] as num?)?.toDouble(),
            y1: (e['y1'] as num?)?.toDouble(),
            t: (e['t'] as num?)?.toDouble(),
            length: (e['L'] as num?)?.toDouble(),
            height: (e['H'] as num?)?.toDouble(),
            lf: (e['Lf'] as num?)?.toDouble(),
            bracing: (e['bracing'] as num?)?.toInt(),
            support: (e['support'] as num?)?.toInt(),
            qU: (e['qU'] as num?)?.toDouble(),
            exposureClass: (e['exposure'] as num?)?.toInt(),
            fireMin: (e['fire'] as num?)?.toInt(),
            rhoPct: (e['rho'] as num?)?.toDouble(),
            puKn: (e['Pu'] as num?)?.toDouble(),
            m2Knm: (e['M2'] as num?)?.toDouble(),
            m1Knm: (e['M1'] as num?)?.toDouble(),
            k: (e['k'] as num?)?.toDouble(),
            // The four numbers the seismic minimums of 6-8-3-3 need. A file
            // written before the clause was built has none of them, and they
            // stay null: the row for that requirement says what it needs rather
            // than reading a default into the blank.
            barDiaMm: (e['barDia'] as num?)?.toDouble(),
            barSpacingMm: (e['barSpacing'] as num?)?.toDouble(),
            hBarDiaMm: (e['hBarDia'] as num?)?.toDouble(),
            hBarSpacingMm: (e['hBarSpacing'] as num?)?.toDouble(),
            endBarCount: (e['endBars'] as num?)?.toInt(),
            endBarDiaMm: (e['endBarDia'] as num?)?.toDouble(),
            // And the layer the drawing put it on, which came with the plan
            // editor. Both fields belong: one is the seismic requirement the
            // walls screen reads, the other is where the drawing put the wall.
            layer: e['layer'] as String?,
          ),
    ];
  } catch (_) {
    return null;
  }
}

/// Writes one row into the project's walls: the row with this name replaces the
/// one already there, and a row with a new name is added at the end.
///
/// This is the only way a wall is written, and the reason is not tidiness. Two
/// writers write this key - the walls screen and the plan editor - and a screen
/// that saves a whole list it read when it opened writes over every row the
/// other writer added since. The wall that disappears was drawn on the plan and
/// designed from it: not a merge conflict, a wall that is not there. Reading the
/// list at the moment of the write is what makes the two writers safe.
void saveWallRow(WallInput wall) {
  final held = projectWalls() ?? const <WallInput>[];
  final out = <WallInput>[];
  var replaced = false;
  for (final w in held) {
    if (w.id == wall.id) {
      out.add(wall);
      replaced = true;
    } else {
      out.add(w);
    }
  }
  if (!replaced) out.add(wall);
  _writeWalls(out);
}

/// Takes one row out of the project's walls, by name, and refuses when the row
/// carries a design.
///
/// A wall with loads is a wall somebody designed: its steel is in the schedule
/// and in the BOQ, and a delete that takes it out is a delete that takes a
/// designed wall out of the building. The refusal returns its reason, so the
/// screen can say why rather than appearing to have done nothing. A name the
/// project does not hold is not an error: the row is already gone.
String? deleteWallRow(String id, {bool fromDesignScreen = false}) {
  final held = projectWalls() ?? const <WallInput>[];
  final row = held.where((w) => w.id == id).firstOrNull;
  // The walls screen shows the design on the row it is deleting, and the tap is
  // deliberate; a drawing surface does not. So the refusal guards the path that
  // has no design in front of it, which is the one that loses a wall silently.
  if (row != null && row.carriesDesign && !fromDesignScreen) {
    return 'wall $id carries a design: its loads are set and its steel is in '
        'the schedule. Clear the loads on the walls screen first, or delete it '
        'there, where the design is on the screen you are deleting.';
  }
  _writeWalls([
    for (final w in held)
      if (w.id != id) w,
  ]);
  return null;
}

/// The next free wall name, read from the store at the moment of the write.
///
/// The count of rows is not the name. A project holding W1 to W4 and W6 has
/// five rows, so `length + 1` is W6 - a wall somebody designed, replaced by a
/// line drawn on a sheet, with the steel that belonged to it. The name comes
/// from the highest number the store holds, never from how many rows there are.
String nextWallId() {
  final held = projectWalls() ?? const <WallInput>[];
  var highest = 0;
  for (final w in held) {
    final m = RegExp(r'^W(\d+)$').firstMatch(w.id);
    if (m == null) continue;
    final n = int.tryParse(m.group(1)!) ?? 0;
    if (n > highest) highest = n;
  }
  return 'W${highest + 1}';
}

/// The one writer of walls/list: the same shape [projectWalls] reads. A row the
/// user typed is his, so it is kept as typed, blanks and all.
void _writeWalls(List<WallInput> walls) {
  AppState.instance.touch(
    'walls',
    'list',
    jsonEncode([
      for (final w in walls)
        {
          'id': w.id,
          // The place, when the row has one. A row without it stays without it,
          // so the file says what the engineer has not decided yet.
          if (w.placed) ...{'x0': w.x0, 'y0': w.y0, 'x1': w.x1, 'y1': w.y1},
          't': w.t,
          if (w.level != null) 'lvl': w.level,
          'L': w.length,
          'H': w.height,
          'Lf': w.lf,
          'bracing': w.bracing,
          'support': w.support,
          'qU': w.qU,
          'exposure': w.exposureClass,
          'fire': w.fireMin,
          'rho': w.rhoPct,
          'Pu': w.puKn,
          'M2': w.m2Knm,
          'M1': w.m1Knm,
          'k': w.k,
          'barDia': w.barDiaMm,
          'barSpacing': w.barSpacingMm,
          'hBarDia': w.hBarDiaMm,
          'hBarSpacing': w.hBarSpacingMm,
          'endBars': w.endBarCount,
          'endBarDia': w.endBarDiaMm,
          // The layer the drawing put it on, so opening the drawing again
          // finds the wall where it was put and not on a default.
          if (w.layer != null) 'layer': w.layer,
        },
    ]),
  );
}
