// The plan drawing itself: the runs (walls and beams), the columns, the holes
// in the floor, and the history of edits.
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

/// One run on the plan: a wall or a beam, drawn between two points at the width
/// it is drawn at. The width is a drawing property, not a design result: it
/// comes from the element he is drawing, and no engine sizes it.
///
/// The layer says what the run is, and it is the only thing that says it: a run
/// on the walls layer is a wall and is written to the walls, a run on the beams
/// layer is a beam and is written to the members. A second field saying the
/// same thing is a second answer that agrees until somebody edits one of them.
class PlanRun {
  const PlanRun({
    required this.id,
    required this.a,
    required this.b,
    this.thicknessM = 0.25,
    this.storeId,
    this.layer = PlanLayer.walls,
    this.level = 0,
  });

  final String id;
  final Offset a;
  final Offset b;
  final double thicknessM;

  /// The storey this run is on, 0 for the lowest. A drawing of a building is a
  /// drawing of one storey at a time: the same wall on the ground floor and on
  /// the fourth are two walls, and a row that cannot say which is which is a
  /// row the engine has to guess about.
  final int level;

  /// The name this run carries in the project's own list, once it has been
  /// written there. The drawing's id is the drawing's; the store's name is the
  /// store's, and the two are kept apart on purpose - a drawing that named its
  /// own rows is how a line drawn on a sheet replaced a wall somebody designed.
  final String? storeId;

  /// The layer this run is drawn on, and the layer it is saved on.
  final PlanLayer layer;

  bool get isBeam => layer == PlanLayer.beams;

  double get lengthM => segmentLength(a, b);
  double get angleDeg => segmentAngleDeg(a, b);
  Offset get mid => (a + b) / 2;

  PlanRun copyWith({
    Offset? a,
    Offset? b,
    double? thicknessM,
    String? storeId,
    PlanLayer? layer,
    int? level,
  }) => PlanRun(
    id: id,
    a: a ?? this.a,
    b: b ?? this.b,
    thicknessM: thicknessM ?? this.thicknessM,
    storeId: storeId ?? this.storeId,
    layer: layer ?? this.layer,
    level: level ?? this.level,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'a': [a.dx, a.dy],
    'b': [b.dx, b.dy],
    't': thicknessM,
    if (storeId != null) 'storeId': storeId,
    'layer': layer.label,
    if (level != 0) 'lvl': level,
  };

  static PlanRun fromJson(Map<String, Object?> j) {
    final a = (j['a'] as List).cast<num>();
    final b = (j['b'] as List).cast<num>();
    return PlanRun(
      id: j['id'] as String,
      a: Offset(a[0].toDouble(), a[1].toDouble()),
      b: Offset(b[0].toDouble(), b[1].toDouble()),
      thicknessM: (j['t'] as num?)?.toDouble() ?? 0.25,
      storeId: j['storeId'] as String?,
      layer: PlanLayer.byLabel('${j['layer'] ?? ''}') ?? PlanLayer.walls,
      level: (j['lvl'] as num?)?.toInt() ?? 0,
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
    this.storeId,
    this.level = 0,
  });

  final String id;
  final Offset at;
  final double sizeM;

  /// The storey this column is on, 0 for the lowest.
  final int level;

  /// The layer this column is drawn on.
  final PlanLayer layer;

  /// The name this column carries in the project's own list, once it has been
  /// written there. A column that exists only on the drawing is a column that
  /// exists nowhere: the model reads the project's list.
  final String? storeId;

  Map<String, Object?> toJson() => {
    'id': id,
    'at': [at.dx, at.dy],
    's': sizeM,
    if (storeId != null) 'storeId': storeId,
    if (level != 0) 'lvl': level,
  };

  static PlanColumn fromJson(Map<String, Object?> j) {
    final at = (j['at'] as List).cast<num>();
    return PlanColumn(
      id: j['id'] as String,
      at: Offset(at[0].toDouble(), at[1].toDouble()),
      sizeM: (j['s'] as num?)?.toDouble() ?? 0.50,
      storeId: j['storeId'] as String?,
      level: (j['lvl'] as num?)?.toInt() ?? 0,
    );
  }
}

/// A hole in the floor, drawn by two opposite corners. It is what the slab
/// engine takes its area out of, so the rectangle here is the model's opening
/// and not a hatch on a picture.
class PlanOpening {
  const PlanOpening({
    required this.id,
    required this.a,
    required this.b,
    this.storeIndex,
    this.level = 0,
  });

  final String id;

  /// Two opposite corners, in the drawing's metres. The box is built from them
  /// so a hole drawn right-to-left is the same hole as one drawn left-to-right.
  final Offset a;
  final Offset b;

  /// The storey whose floor this hole is in.
  final int level;

  /// Which opening in the project's own list this rectangle is, once it has
  /// been written there. The list is the store's, so the drawing holds the
  /// position in it and not a name it invented.
  final int? storeIndex;

  PlanBox get box => PlanBox(
    minX: math.min(a.dx, b.dx),
    minY: math.min(a.dy, b.dy),
    maxX: math.max(a.dx, b.dx),
    maxY: math.max(a.dy, b.dy),
  );

  double get areaM2 => box.width * box.height;

  PlanOpening copyWith({Offset? a, Offset? b, int? storeIndex}) => PlanOpening(
    id: id,
    a: a ?? this.a,
    b: b ?? this.b,
    storeIndex: storeIndex ?? this.storeIndex,
  );

  PlanOpening shifted(Offset d) => copyWith(a: a + d, b: b + d);

  Map<String, Object?> toJson() => {
    'id': id,
    'a': [a.dx, a.dy],
    'b': [b.dx, b.dy],
    if (storeIndex != null) 'i': storeIndex,
  };

  static PlanOpening fromJson(Map<String, Object?> j) {
    final a = (j['a'] as List).cast<num>();
    final b = (j['b'] as List).cast<num>();
    return PlanOpening(
      id: j['id'] as String,
      a: Offset(a[0].toDouble(), a[1].toDouble()),
      b: Offset(b[0].toDouble(), b[1].toDouble()),
      storeIndex: (j['i'] as num?)?.toInt(),
    );
  }
}

/// A box on the drawing sheet, in metres, with Y up.
class PlanBox {
  const PlanBox({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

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

enum PlanHitKind { run, column, opening }

/// The drawing.
class PlanDoc {
  const PlanDoc({
    this.runs = const <PlanRun>[],
    this.columns = const <PlanColumn>[],
    this.openings = const <PlanOpening>[],
    this.seq = 0,
  });

  static const PlanDoc empty = PlanDoc();

  /// Every run on the drawing, walls and beams together. [walls] and [beams]
  /// are the two halves, and the layer is what splits them.
  final List<PlanRun> runs;
  final List<PlanColumn> columns;
  final List<PlanOpening> openings;

  /// The id counter. It travels with the document so undo restores the ids of
  /// the elements that are still there and a redo cannot hand a new element the
  /// id of a deleted one.
  final int seq;

  List<PlanRun> get walls => [
    for (final r in runs)
      if (!r.isBeam) r,
  ];

  List<PlanRun> get beams => [
    for (final r in runs)
      if (r.isBeam) r,
  ];

  bool get isEmpty => runs.isEmpty && columns.isEmpty && openings.isEmpty;
  bool get isNotEmpty => !isEmpty;

  /// One copy of this drawing with the parts that changed. Every mutator goes
  /// through here, so a mutator that forgets a list is not a mutator that
  /// quietly deletes what it forgot: there is only one place that builds a
  /// drawing.
  PlanDoc _copy({
    List<PlanRun>? runs,
    List<PlanColumn>? columns,
    List<PlanOpening>? openings,
    int? seq,
  }) => PlanDoc(
    runs: runs ?? this.runs,
    columns: columns ?? this.columns,
    openings: openings ?? this.openings,
    seq: seq ?? this.seq,
  );

  /// This drawing on one storey: what the sheet shows, what he can pick, and
  /// what the hit test can reach. The document keeps every storey; the sheet
  /// is one of them.
  PlanDoc onLevel(int level) => level == 0 && _allOnLevelZero
      ? this
      : _copy(
          runs: [
            for (final r in runs)
              if (r.level == level) r,
          ],
          columns: [
            for (final c in columns)
              if (c.level == level) c,
          ],
          openings: [
            for (final o in openings)
              if (o.level == level) o,
          ],
        );

  bool get _allOnLevelZero =>
      runs.every((r) => r.level == 0) &&
      columns.every((c) => c.level == 0) &&
      openings.every((o) => o.level == 0);

  /// The storeys this drawing has anything on, lowest first.
  List<int> get levels => {
    for (final r in runs) r.level,
    for (final c in columns) c.level,
    for (final o in openings) o.level,
  }.toList()..sort();

  /// The segments and points the snap engine works from: a beam is a run, and a
  /// point on it is as good a place to start a wall as a point on a wall.
  List<(Offset, Offset)> get segments => [for (final r in runs) (r.a, r.b)];

  List<Offset> get snapPoints => [
    for (final r in runs) ...[r.a, r.b],
    for (final c in columns) c.at,
    for (final o in openings) ...[o.box.bottomLeft, o.box.topRight],
  ];

  double get totalWallLengthM => walls.fold(0.0, (a, w) => a + w.lengthM);
  double get totalBeamLengthM => beams.fold(0.0, (a, b) => a + b.lengthM);
  double get totalOpeningAreaM2 => openings.fold(0.0, (a, o) => a + o.areaM2);

  /// The box the drawing occupies, walls and beams at their thickness, columns
  /// at their size and holes at their edges, or null when nothing is drawn. It
  /// is a box in the drawing's own coordinates, where Y is up: minY is the
  /// lowest point on the sheet, not the top of the screen, so nothing here can
  /// be read upside down.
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

    for (final r in runs) {
      final half = r.thicknessM / 2;
      final d = r.b - r.a;
      final len = d.distance;
      final n = len < 1e-9
          ? Offset.zero
          : Offset(-d.dy / len, d.dx / len) * half;
      for (final p in [r.a + n, r.b + n, r.b - n, r.a - n]) {
        take(p);
      }
    }
    for (final c in columns) {
      take(c.at - Offset(c.sizeM / 2, c.sizeM / 2));
      take(c.at + Offset(c.sizeM / 2, c.sizeM / 2));
    }
    for (final o in openings) {
      take(o.box.bottomLeft);
      take(o.box.topRight);
    }
    return PlanBox(minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  /// The box the building sets out to: the runs' own centre lines, without the
  /// thickness around them and without the columns' footprint.
  ///
  /// The overall dimension on the sheet is the set-out dimension, so it is the
  /// distance between the wall lines - 12.000 m on a 12 m grid, not 12.500 m,
  /// which is what [bounds] reads once a 500 mm column is taken at half its size
  /// on each side. [bounds] is what the drawing has to fit on the screen; this
  /// is what the dimension line says.
  PlanBox? get setOut {
    if (runs.isEmpty) return null;
    double minX = double.infinity, minY = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity;
    for (final r in runs) {
      for (final p in [r.a, r.b]) {
        if (p.dx < minX) minX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy > maxY) maxY = p.dy;
      }
    }
    return PlanBox(minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  /// The middle of the drawn runs, used to send each wall's dimension line
  /// outwards instead of across the plan.
  Offset? get centroid {
    if (runs.isEmpty) return null;
    var sum = Offset.zero;
    for (final r in runs) {
      sum += r.mid;
    }
    return sum / runs.length.toDouble();
  }

  PlanDoc addWall(
    Offset a,
    Offset b, {
    required double thicknessM,
    int level = 0,
  }) => _addRun(
    a,
    b,
    thicknessM: thicknessM,
    layer: PlanLayer.walls,
    level: level,
  );

  /// A beam drawn by hand: a member whose ends are where he put them, which is
  /// what the grid cannot generate.
  PlanDoc addBeam(
    Offset a,
    Offset b, {
    required double widthM,
    int level = 0,
  }) => _addRun(a, b, thicknessM: widthM, layer: PlanLayer.beams, level: level);

  PlanDoc _addRun(
    Offset a,
    Offset b, {
    required double thicknessM,
    required PlanLayer layer,
    int level = 0,
  }) {
    if (segmentLength(a, b) < 0.02) return this;
    // From the highest name in the drawing, never from how many there are:
    // delete W3, draw again, and the count hands the new wall W3.
    final n = math.max(seq, _highestName()) + 1;
    final prefix = layer == PlanLayer.beams ? 'B' : 'W';
    return _copy(
      runs: [
        ...runs,
        PlanRun(
          id: '$prefix$n',
          a: a,
          b: b,
          thicknessM: thicknessM,
          layer: layer,
          level: level,
        ),
      ],
      seq: n,
    );
  }

  PlanDoc addColumn(Offset at, {required double sizeM, int level = 0}) {
    // One column to a point. Placing a second one on the same centre would
    // double the count without drawing anything.
    for (final c in columns) {
      if ((c.at - at).distance < 0.02) return this;
    }
    final n = math.max(seq, _highestName()) + 1;
    return _copy(
      columns: [
        ...columns,
        PlanColumn(id: 'C$n', at: at, sizeM: sizeM, level: level),
      ],
      seq: n,
    );
  }

  /// A hole in the floor, from two opposite corners.
  PlanDoc addOpening(Offset a, Offset b, {int level = 0}) {
    final box = PlanBox(
      minX: math.min(a.dx, b.dx),
      minY: math.min(a.dy, b.dy),
      maxX: math.max(a.dx, b.dx),
      maxY: math.max(a.dy, b.dy),
    );
    // A hole narrower than 100 mm is a slip of the finger, not a stair well.
    if (box.width < 0.10 || box.height < 0.10) return this;
    final n = math.max(seq, _highestName()) + 1;
    return _copy(
      openings: [
        ...openings,
        PlanOpening(id: 'O$n', a: a, b: b, level: level),
      ],
      seq: n,
    );
  }

  /// The highest number any run, column or hole in this drawing carries.
  int _highestName() {
    var highest = 0;
    for (final id in [
      for (final r in runs) r.id,
      for (final c in columns) c.id,
      for (final o in openings) o.id,
    ]) {
      final n = int.tryParse(RegExp(r'\d+$').stringMatch(id) ?? '');
      if (n != null && n > highest) highest = n;
    }
    return highest;
  }

  /// The same drawing with one run on another layer. The layer is what the run
  /// is, so moving between the walls and the beams makes a member of it, and
  /// the name it carried in the other store goes with the old kind: the row is
  /// written again where it now belongs.
  PlanDoc withLayer(String id, PlanLayer layer) => _copy(
    runs: [
      for (final r in runs)
        if (r.id == id)
          PlanRun(
            id: r.id,
            a: r.a,
            b: r.b,
            thicknessM: r.thicknessM,
            layer: layer,
            // copyWith keeps the name it already has when it is handed
            // none, and here none is the answer: the row belongs to the
            // kind the run was, so a run that changes kind has no name in
            // the other list until it is written there.
            storeId: layer == r.layer ? r.storeId : null,
          )
        else
          r,
    ],
  );

  /// The same drawing with one run's name in the project recorded.
  PlanDoc withStoreId(String id, String storeId) => _copy(
    runs: [
      for (final r in runs)
        if (r.id == id) r.copyWith(storeId: storeId) else r,
    ],
  );

  /// The same drawing with its holes taken from the list that holds them, each
  /// carrying its place in that list. The holes are the project's, not the
  /// drawing's: this is how the drawing shows what the list says.
  PlanDoc withOpenings(List<PlanOpening> rows) => _copy(openings: rows);

  /// The same drawing with one column's name in the project recorded.
  PlanDoc withColumnStoreId(String id, String storeId) => _copy(
    columns: [
      for (final c in columns)
        if (c.id == id)
          PlanColumn(id: c.id, at: c.at, sizeM: c.sizeM, storeId: storeId)
        else
          c,
    ],
  );

  /// The same drawing with one hole's place in the project's list recorded.
  PlanDoc withOpeningIndex(String id, int index) => _copy(
    openings: [
      for (final o in openings)
        if (o.id == id) o.copyWith(storeIndex: index) else o,
    ],
  );

  /// The same drawing with one element moved by [delta], keeping its name in
  /// the project: a wall that moves is the same wall, not a new one, and the
  /// row it carries is updated where it stands.
  PlanDoc move(String id, Offset delta) => _copy(
    runs: [
      for (final r in runs)
        if (r.id == id) r.copyWith(a: r.a + delta, b: r.b + delta) else r,
    ],
    columns: [
      for (final c in columns)
        if (c.id == id)
          PlanColumn(
            id: c.id,
            at: c.at + delta,
            sizeM: c.sizeM,
            storeId: c.storeId,
          )
        else
          c,
    ],
    openings: [
      for (final o in openings)
        if (o.id == id) o.shifted(delta) else o,
    ],
  );

  /// One copy of an element, offset by [delta]. The copy is a new element with
  /// a new name and no name in the project: it is written as its own row.
  /// Several members moved by the same distance, as one edit.
  ///
  /// Picking more than one member is only useful if what happens to them
  /// happens to all of them at once: one drag, one undo, and no member left
  /// behind because it was picked a frame later.
  PlanDoc moveMany(Set<String> ids, Offset delta) {
    if (ids.isEmpty || delta == Offset.zero) return this;
    return _copy(
      runs: [
        for (final r in runs)
          if (ids.contains(r.id))
            r.copyWith(a: r.a + delta, b: r.b + delta)
          else
            r,
      ],
      columns: [
        for (final c in columns)
          if (ids.contains(c.id))
            PlanColumn(
              id: c.id,
              at: c.at + delta,
              sizeM: c.sizeM,
              layer: c.layer,
              storeId: c.storeId,
              level: c.level,
            )
          else
            c,
      ],
      openings: [
        for (final o in openings)
          if (ids.contains(o.id))
            o.copyWith(a: o.a + delta, b: o.b + delta)
          else
            o,
      ],
    );
  }

  PlanDoc duplicate(String id, Offset delta) {
    final run = runById(id);
    if (run != null) {
      return _addRun(
        run.a + delta,
        run.b + delta,
        thicknessM: run.thicknessM,
        layer: run.layer,
      );
    }
    final column = columnById(id);
    if (column != null) {
      return addColumn(column.at + delta, sizeM: column.sizeM);
    }
    final opening = openingById(id);
    if (opening != null) {
      return addOpening(opening.a + delta, opening.b + delta);
    }
    return this;
  }

  /// A run turned by [deg] about its own midpoint, or a column left alone: a
  /// square column has nothing to turn.
  PlanDoc rotate(String id, double deg) {
    final run = runById(id);
    if (run == null) return this;
    final m = run.mid;
    final rad = deg * math.pi / 180;
    final cos = math.cos(rad), sin = math.sin(rad);
    Offset turn(Offset p) {
      final d = p - m;
      return m + Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos);
    }

    return _copy(
      runs: [
        for (final r in runs)
          if (r.id == id) r.copyWith(a: turn(r.a), b: turn(r.b)) else r,
      ],
    );
  }

  /// A run given a new length: the end that was drawn first stays where it is
  /// and the other one moves along the run, so the dimension changes the
  /// drawing instead of the drawing being a picture of a number.
  PlanDoc withLength(String id, double lengthM) {
    final run = runById(id);
    if (run == null || lengthM <= 0 || !lengthM.isFinite) return this;
    final d = run.b - run.a;
    final len = d.distance;
    final dir = len < 1e-6 ? const Offset(1, 0) : d / len;
    final end = run.a + dir * lengthM;
    if ((end - run.b).distance < 1e-9) return this;
    return _copy(
      runs: [
        for (final r in runs)
          if (r.id == id) r.copyWith(b: end) else r,
      ],
    );
  }

  /// One end of a run moved, the other held.
  ///
  /// This is how a wall is corrected: the corner the user got wrong is the
  /// thing they pick up, and the wall they drew stays the wall - same id, same
  /// thickness, same storey - with one end in a new place. Drawing it again
  /// would be a second wall, a second row in the project and a second undo.
  ///
  /// A run has no length of its own until it has two ends, so a run dragged
  /// onto its own other end is refused: a zero-length wall is not a wall.
  PlanDoc withEndpoint(String id, {required bool start, required Offset at}) {
    final run = runById(id);
    if (run == null) return this;
    final moving = start ? run.a : run.b;
    final held = start ? run.b : run.a;
    if ((at - moving).distance < 1e-9) return this;
    if ((at - held).distance < 1e-6) return this;
    return _copy(
      runs: [
        for (final r in runs)
          if (r.id == id) start ? r.copyWith(a: at) : r.copyWith(b: at) else r,
      ],
    );
  }

  /// A column given a new section, held by its centre: the size is drawn in
  /// plan, so the drawing is where it is seen.
  PlanDoc withColumnSize(String id, double sizeM) {
    final c = columnById(id);
    if (c == null || sizeM <= 0 || !sizeM.isFinite) return this;
    if ((c.sizeM - sizeM).abs() < 1e-9) return this;
    return _copy(
      columns: [
        for (final k in columns)
          if (k.id == id)
            PlanColumn(
              id: k.id,
              at: k.at,
              sizeM: sizeM,
              layer: k.layer,
              storeId: k.storeId,
            )
          else
            k,
      ],
    );
  }

  PlanDoc remove(String id) {
    final runs2 = [
      for (final r in runs)
        if (r.id != id) r,
    ];
    final columns2 = [
      for (final c in columns)
        if (c.id != id) c,
    ];
    final openings2 = [
      for (final o in openings)
        if (o.id != id) o,
    ];
    if (runs2.length == runs.length &&
        columns2.length == columns.length &&
        openings2.length == openings.length) {
      return this;
    }
    return _copy(runs: runs2, columns: columns2, openings: openings2);
  }

  /// The element within [tolM] of [p]. A hole is picked from anywhere inside
  /// it, then a column, then a beam, then a wall, so an element drawn on top of
  /// another can still be reached.
  PlanHit? hitTest(Offset p, {double tolM = 0.12}) {
    for (final o in openings) {
      final b = o.box;
      if (p.dx >= b.minX - tolM &&
          p.dx <= b.maxX + tolM &&
          p.dy >= b.minY - tolM &&
          p.dy <= b.maxY + tolM) {
        return PlanHit(PlanHitKind.opening, o.id);
      }
    }
    PlanHit? best;
    var bestD = double.infinity;
    for (final c in columns) {
      final d = (c.at - p).distance - c.sizeM / 2;
      if (d <= tolM && d < bestD) {
        bestD = d;
        best = PlanHit(PlanHitKind.column, c.id);
      }
    }
    for (final r in runs) {
      final q = nearestOnSegment(p, r.a, r.b);
      final d = (q - p).distance - r.thicknessM / 2;
      if (d <= tolM && d < bestD) {
        bestD = d;
        best = PlanHit(PlanHitKind.run, r.id);
      }
    }
    return best;
  }

  PlanRun? runById(String id) {
    for (final r in runs) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// The run by its name in the project's own list.
  PlanRun? runByStoreId(String storeId) {
    for (final r in runs) {
      if (r.storeId == storeId) return r;
    }
    return null;
  }

  PlanColumn? columnById(String id) {
    for (final c in columns) {
      if (c.id == id) return c;
    }
    return null;
  }

  PlanOpening? openingById(String id) {
    for (final o in openings) {
      if (o.id == id) return o;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    // 'walls' is the key earlier drawings wrote, and it holds every run:
    // renaming it would leave a saved drawing that opens with its beams
    // missing, which is a worse thing than a key that says less than it
    // means.
    'walls': [for (final r in runs) r.toJson()],
    'columns': [for (final c in columns) c.toJson()],
    'openings': [for (final o in openings) o.toJson()],
    'seq': seq,
  };

  static PlanDoc fromJson(Map<String, Object?> j) => PlanDoc(
    runs: [
      for (final r in (j['walls'] as List? ?? const []))
        PlanRun.fromJson((r as Map).cast<String, Object?>()),
    ],
    columns: [
      for (final c in (j['columns'] as List? ?? const []))
        PlanColumn.fromJson((c as Map).cast<String, Object?>()),
    ],
    openings: [
      for (final o in (j['openings'] as List? ?? const []))
        PlanOpening.fromJson((o as Map).cast<String, Object?>()),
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
    take(j['openings']);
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

  /// Open a gesture: the state to come back to is recorded, and every frame of
  /// the gesture overwrites the entry above it.
  ///
  /// A drag is one edit, not sixty. Pushing a frame per pointer move would fill
  /// the stack with a drag the user has to undo sixty times, and never pushing
  /// would leave him no way back at all.
  void liveBegin() {
    final d = doc;
    if (_index < _stack.length - 1) {
      _stack.removeRange(_index + 1, _stack.length);
    }
    _stack.add(d);
    if (_stack.length > _limit) _stack.removeAt(0);
    _index = _stack.length - 1;
  }

  /// Replace the state the open gesture has reached.
  void live(PlanDoc next) {
    _stack[_index] = next;
  }

  /// Close the gesture. A gesture that moved nothing leaves no entry, so undo
  /// still takes one tap per edit.
  void liveEnd() {
    if (_index > 0 && identical(_stack[_index], _stack[_index - 1])) {
      _stack.removeAt(_index);
      _index--;
    }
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
