// The plan drawing itself: walls, columns, and the history of edits.
//
// A drawing is a value, not a widget's private list. Every edit makes a new
// drawing, and the undo stack holds the old ones, so undo cannot half-undo a
// wall and leave a column behind. The document is also what the model screen
// reads when the drawn columns form a grid it can compute from.
//
// Positions are metres, Y up, origin at the drawing's own (0, 0). Nothing here
// knows about pixels.

import 'dart:math' as math;
import 'dart:ui';

import 'plan_geometry.dart';
import 'plan_layers.dart';

/// One wall: a straight run between two points, with the thickness it is drawn
/// at. The thickness is a drawing property, not a design result: it comes from
/// the wall he is drawing, and no engine sizes it.
class PlanWall {
  const PlanWall({
    required this.id,
    required this.a,
    required this.b,
    this.thicknessM = 0.25,
    this.storeId,
    this.layer = PlanLayer.walls,
  });

  final String id;
  final Offset a;
  final Offset b;
  final double thicknessM;

  /// The name this wall carries in the project's own list, once it has been
  /// written there. The drawing's id is the drawing's; the store's name is the
  /// store's, and the two are kept apart on purpose - a drawing that named its
  /// own rows is how a line drawn on a sheet replaced a wall somebody designed.
  final String? storeId;

  /// The layer this wall is drawn on, and the layer it is saved on.
  final PlanLayer layer;

  double get lengthM => segmentLength(a, b);
  double get angleDeg => segmentAngleDeg(a, b);
  Offset get mid => (a + b) / 2;

  PlanWall copyWith({
    Offset? a,
    Offset? b,
    double? thicknessM,
    String? storeId,
    PlanLayer? layer,
  }) =>
      PlanWall(
        id: id,
        a: a ?? this.a,
        b: b ?? this.b,
        thicknessM: thicknessM ?? this.thicknessM,
        storeId: storeId ?? this.storeId,
        layer: layer ?? this.layer,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'a': [a.dx, a.dy],
        'b': [b.dx, b.dy],
        't': thicknessM,
        if (storeId != null) 'storeId': storeId,
        'layer': layer.label,
      };

  static PlanWall fromJson(Map<String, Object?> j) {
    final a = (j['a'] as List).cast<num>();
    final b = (j['b'] as List).cast<num>();
    return PlanWall(
      id: j['id'] as String,
      a: Offset(a[0].toDouble(), a[1].toDouble()),
      b: Offset(b[0].toDouble(), b[1].toDouble()),
      thicknessM: (j['t'] as num?)?.toDouble() ?? 0.25,
      storeId: j['storeId'] as String?,
      layer: PlanLayer.byLabel('${j['layer'] ?? ''}') ?? PlanLayer.walls,
    );
  }
}

/// One column, placed by its centre. The size is the section drawn in plan,
/// which is his schedule's 500 mm until a column engine sizes it.
class PlanColumn {
  const PlanColumn({
    required this.id,
    required this.at,
    this.sizeM = 0.50,
    this.layer = PlanLayer.columns,
  });

  final String id;
  final Offset at;
  final double sizeM;

  /// The layer this column is drawn on.
  final PlanLayer layer;

  Map<String, Object?> toJson() => {
        'id': id,
        'at': [at.dx, at.dy],
        's': sizeM,
      };

  static PlanColumn fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return PlanColumn(
      id: j['id'] as String,
      at: Offset(at[0].toDouble(), at[1].toDouble()),
      sizeM: (j['s'] as num?)?.toDouble() ?? 0.50,
    );
  }
}

/// A box on the drawing sheet, in metres, with Y up.
class PlanBox {
  const PlanBox({required this.minX, required this.minY, required this.maxX, required this.maxY});

  final double minX, minY, maxX, maxY;

  double get width => maxX - minX;
  double get height => maxY - minY;
  Offset get center => Offset((minX + maxX) / 2, (minY + maxY) / 2);
  Offset get bottomLeft => Offset(minX, minY);
  Offset get topRight => Offset(maxX, maxY);
}

/// What a tap on the canvas landed on.
class PlanHit {
  const PlanHit(this.kind, this.id);
  final PlanHitKind kind;
  final String id;
}

enum PlanHitKind { wall, column }

/// The drawing.
class PlanDoc {
  const PlanDoc({
    this.walls = const <PlanWall>[],
    this.columns = const <PlanColumn>[],
    this.seq = 0,
  });

  static const PlanDoc empty = PlanDoc();

  final List<PlanWall> walls;
  final List<PlanColumn> columns;

  /// The id counter. It travels with the document so undo restores the ids of
  /// the elements that are still there and a redo cannot hand a new element the
  /// id of a deleted one.
  final int seq;

  bool get isEmpty => walls.isEmpty && columns.isEmpty;

  /// The segments and points the snap engine works from.
  List<(Offset, Offset)> get segments => [for (final w in walls) (w.a, w.b)];

  List<Offset> get snapPoints => [
        for (final w in walls) ...[w.a, w.b],
        for (final c in columns) c.at,
      ];

  double get totalWallLengthM => walls.fold(0.0, (a, w) => a + w.lengthM);

  /// The box the drawing occupies, walls at their thickness and columns at
  /// their size, or null when nothing is drawn. It is a box in the drawing's
  /// own coordinates, where Y is up: minY is the lowest point on the sheet, not
  /// the top of the screen, so nothing here can be read upside down.
  PlanBox? get bounds {
    if (isEmpty) return null;
    double minX = double.infinity, minY = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity;
    void take(Offset p) {
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }

    for (final w in walls) {
      final half = w.thicknessM / 2;
      final d = w.b - w.a;
      final len = d.distance;
      final n = len < 1e-9 ? Offset.zero : Offset(-d.dy / len, d.dx / len) * half;
      for (final p in [w.a + n, w.b + n, w.b - n, w.a - n]) {
        take(p);
      }
    }
    for (final c in columns) {
      take(c.at - Offset(c.sizeM / 2, c.sizeM / 2));
      take(c.at + Offset(c.sizeM / 2, c.sizeM / 2));
    }
    return PlanBox(minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  /// The middle of the drawn walls, used to send each wall's dimension line
  /// outwards instead of across the plan.
  Offset? get centroid {
    if (walls.isEmpty) return null;
    var sum = Offset.zero;
    for (final w in walls) {
      sum += w.mid;
    }
    return sum / walls.length.toDouble();
  }

  PlanDoc addWall(Offset a, Offset b, {required double thicknessM}) {
    if (segmentLength(a, b) < 0.02) return this;
    // From the highest name in the drawing, never from how many walls there
    // are: delete W3, draw again, and the count hands the new wall W3.
    final n = math.max(seq, _highestName()) + 1;
    return PlanDoc(
      walls: [...walls, PlanWall(id: 'W$n', a: a, b: b, thicknessM: thicknessM)],
      columns: columns,
      seq: n,
    );
  }

  PlanDoc addColumn(Offset at, {required double sizeM}) {
    // One column to a point. Placing a second one on the same centre would
    // double the count without drawing anything.
    for (final c in columns) {
      if ((c.at - at).distance < 0.02) return this;
    }
    final n = math.max(seq, _highestName()) + 1;
    return PlanDoc(
      walls: walls,
      columns: [...columns, PlanColumn(id: 'C$n', at: at, sizeM: sizeM)],
      seq: n,
    );
  }

  /// The highest number any wall or column in this drawing carries.
  int _highestName() {
    var highest = 0;
    for (final id in [
      for (final w in walls) w.id,
      for (final c in columns) c.id,
    ]) {
      final n = int.tryParse(RegExp(r'\d+$').stringMatch(id) ?? '');
      if (n != null && n > highest) highest = n;
    }
    return highest;
  }

  /// The same drawing with one wall on another layer.
  PlanDoc withLayer(String id, PlanLayer layer) => PlanDoc(
        walls: [
          for (final w in walls)
            if (w.id == id) w.copyWith(layer: layer) else w,
        ],
        columns: columns,
        seq: seq,
      );

  /// The same drawing with one wall's name in the project recorded.
  PlanDoc withStoreId(String id, String storeId) => PlanDoc(
        walls: [
          for (final w in walls)
            if (w.id == id) w.copyWith(storeId: storeId) else w,
        ],
        columns: columns,
        seq: seq,
      );

  /// The same drawing with one wall moved by [delta], keeping its name in the
  /// project: a wall that moves is the same wall, not a new one, and the row it
  /// carries is updated where it stands.
  PlanDoc move(String id, Offset delta) => PlanDoc(
        walls: [
          for (final w in walls)
            if (w.id == id)
              w.copyWith(a: w.a + delta, b: w.b + delta)
            else
              w,
        ],
        columns: [
          for (final c in columns)
            if (c.id == id)
              PlanColumn(id: c.id, at: c.at + delta, sizeM: c.sizeM)
            else
              c,
        ],
        seq: seq,
      );

  /// One copy of an element, offset by [delta]. The copy is a new element with
  /// a new name and no name in the project: it is written as its own row.
  PlanDoc duplicate(String id, Offset delta) {
    final wall = walls.where((w) => w.id == id).firstOrNull;
    if (wall != null) {
      final next = addWall(wall.a + delta, wall.b + delta,
          thicknessM: wall.thicknessM);
      return next;
    }
    final column = columns.where((c) => c.id == id).firstOrNull;
    if (column != null) {
      return addColumn(column.at + delta, sizeM: column.sizeM);
    }
    return this;
  }

  /// A wall turned by [deg] about its own midpoint, or a column left alone: a
  /// square column has nothing to turn.
  PlanDoc rotate(String id, double deg) {
    final wall = walls.where((w) => w.id == id).firstOrNull;
    if (wall == null) return this;
    final m = wall.mid;
    final rad = deg * math.pi / 180;
    final cos = math.cos(rad), sin = math.sin(rad);
    Offset turn(Offset p) {
      final d = p - m;
      return m + Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos);
    }

    return PlanDoc(
      walls: [
        for (final w in walls)
          if (w.id == id) w.copyWith(a: turn(w.a), b: turn(w.b)) else w,
      ],
      columns: columns,
      seq: seq,
    );
  }

  PlanDoc remove(String id) {
    final walls2 = [for (final w in walls) if (w.id != id) w];
    final columns2 = [for (final c in columns) if (c.id != id) c];
    if (walls2.length == walls.length && columns2.length == columns.length) return this;
    return PlanDoc(walls: walls2, columns: columns2, seq: seq);
  }

  /// The element within [tolM] of [p], walls before columns so a column sitting
  /// on a wall can still be picked.
  PlanHit? hitTest(Offset p, {double tolM = 0.12}) {
    PlanHit? best;
    var bestD = double.infinity;
    for (final c in columns) {
      final d = (c.at - p).distance - c.sizeM / 2;
      if (d <= tolM && d < bestD) {
        bestD = d;
        best = PlanHit(PlanHitKind.column, c.id);
      }
    }
    for (final w in walls) {
      final q = nearestOnSegment(p, w.a, w.b);
      final d = (q - p).distance - w.thicknessM / 2;
      if (d <= tolM && d < bestD) {
        bestD = d;
        best = PlanHit(PlanHitKind.wall, w.id);
      }
    }
    return best;
  }

  PlanWall? wallById(String id) {
    for (final w in walls) {
      if (w.id == id) return w;
    }
    return null;
  }

  PlanColumn? columnById(String id) {
    for (final c in columns) {
      if (c.id == id) return c;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
        'walls': [for (final w in walls) w.toJson()],
        'columns': [for (final c in columns) c.toJson()],
        'seq': seq,
      };

  static PlanDoc fromJson(Map<String, Object?> j) => PlanDoc(
        walls: [
          for (final w in (j['walls'] as List? ?? const []))
            PlanWall.fromJson((w as Map).cast<String, Object?>()),
        ],
        columns: [
          for (final c in (j['columns'] as List? ?? const []))
            PlanColumn.fromJson((c as Map).cast<String, Object?>()),
        ],
        // The counter starts above the highest name in the file, not at the
        // number it was saved with: a drawing that lost a wall and was saved
        // would otherwise hand the next wall the name of the one that went.
        seq: _highestIn(j) ?? (j['seq'] as num?)?.toInt() ?? 0,
      );

  static int? _highestIn(Map<String, Object?> j) {
    var highest = 0;
    void take(Object? list) {
      for (final e in (list as List? ?? const [])) {
        final id = '${(e as Map)['id'] ?? ''}';
        final n = int.tryParse(RegExp(r'\d+$').stringMatch(id) ?? '');
        if (n != null && n > highest) highest = n;
      }
    }

    take(j['walls']);
    take(j['columns']);
    return highest == 0 ? null : highest;
  }
}

/// Undo and redo over whole documents. A drawing is small enough that keeping
/// the old ones is cheaper than proving a partial undo is correct.
class PlanHistory {
  PlanHistory([PlanDoc? initial])
      : _stack = [initial ?? PlanDoc.empty],
        _index = 0;

  static const int _limit = 80;

  final List<PlanDoc> _stack;
  int _index;

  PlanDoc get doc => _stack[_index];
  bool get canUndo => _index > 0;
  bool get canRedo => _index < _stack.length - 1;
  int get undoDepth => _index;
  int get redoDepth => _stack.length - 1 - _index;

  /// Record a new state. Nothing is recorded when the edit changed nothing, so
  /// undo never takes two taps to do one thing.
  void push(PlanDoc next) {
    // Every mutator returns the same document when it changed nothing, so an
    // edit that did not happen never costs an undo.
    if (identical(next, doc)) return;
    if (_index < _stack.length - 1) {
      _stack.removeRange(_index + 1, _stack.length);
    }
    _stack.add(next);
    if (_stack.length > _limit) _stack.removeAt(0);
    _index = _stack.length - 1;
  }

  bool undo() {
    if (!canUndo) return false;
    _index--;
    return true;
  }

  bool redo() {
    if (!canRedo) return false;
    _index++;
    return true;
  }

  /// Start over from a drawing that came from outside the editor.
  void reset(PlanDoc d) {
    _stack
      ..clear()
      ..add(d);
    _index = 0;
  }
}
