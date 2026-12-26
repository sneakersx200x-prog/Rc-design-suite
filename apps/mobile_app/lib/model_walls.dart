// The walls the project holds, as the drawing needs them.
//
// A wall row on the walls screen is a design input: a thickness, a height, and
// the numbers the code asks for. Only a row that also says where it stands in
// the plan can be drawn, and the drawing must not guess: a wall in the wrong
// place is a wrong building, and it looks as finished as a right one.

import 'building_model.dart';
import 'wall_engine.dart';

/// The project's walls, or null when none of them says where it stands.
///
/// [walls] itself being null (no walls in the project) and every wall being
/// unplaced both come back as null, because the drawing shows nothing in either
/// case. The walls screen is where the difference is said in words.
List<WallNode>? modelWalls(List<WallInput>? walls) {
  if (walls == null || walls.isEmpty) return null;
  final out = <WallNode>[];
  for (final w in walls) {
    if (!w.placed) continue;
    final t = w.t, h = w.height;
    if (t == null || h == null) continue;
    final x0 = w.x0!, y0 = w.y0!, x1 = w.x1!, y1 = w.y1!;
    // A run with no length is a point, and a point is not a wall.
    if ((x1 - x0).abs() < 1e-9 && (y1 - y0).abs() < 1e-9) continue;
    if (t <= 0 || h <= 0) continue;
    out.add(
      WallNode(
        id: w.id,
        x0: x0,
        y0: y0,
        x1: x1,
        y1: y1,
        thicknessM: t / 1000,
        heightM: h / 1000,
        floor: w.level,
      ),
    );
  }
  return out.isEmpty ? null : out;
}

/// The walls the project holds that the drawing cannot place, by name, so a
/// screen can name them instead of leaving him to wonder why they are missing.
List<String> unplacedWalls(List<WallInput>? walls) => [
  for (final w in walls ?? const <WallInput>[])
    if (!w.placed) w.id,
];
