// The footings the app designs, held by the app.
//
// The engine takes a list of columns and returns a footing for each. What the
// app has to hold is that list: the column, its load, its two moments, and where
// it sits in the plan, because the position decides how much of the base is
// available for the footing. There is no file in this path and nothing to open:
// the project starts with the columns the engineer enters, and the design is
// recomputed from them every time one changes.
//
// The starter rows are a plain two-by-two grid of columns carrying the loads an
// ordinary floor puts on them. They are a starting point an engineer edits, not
// a design, and nothing on the screen calls them anything else.
import 'dart:convert';

import 'footing_engine.dart';

class FootingColumn {
  FootingColumn({
    required this.code,
    required this.type,
    required this.puKN,
    required this.columnBMm,
    required this.columnHMm,
    required this.mxKNm,
    required this.myKNm,
    this.dowelCount = 8,
  });

  final String code;
  FootingType type;
  double puKN;
  double columnBMm, columnHMm;
  double mxKNm, myKNm;
  int dowelCount;

  FootingInput toInput() => FootingInput(
    code: code,
    type: type,
    puKN: puKN,
    columnBMm: columnBMm,
    columnHMm: columnHMm,
    mxKNm: mxKNm,
    myKNm: myKNm,
    dowelCount: dowelCount,
  );
}

/// The project's footings: a list the engineer edits, and the design the engine
/// makes of it.
class FootingsProject {
  FootingsProject({
    List<FootingColumn>? columns,
    this.config = const FootingsConfig(),
  }) : columns = columns ?? starterColumns();

  /// The project the app is working on. One instance, so a column the engineer
  /// edits on the footings screen is the same column the schedules and the
  /// report design from - a second copy would let the two disagree without
  /// either of them saying so.
  static FootingsProject shared = FootingsProject();

  /// Back to the starter columns. Tests use it so one test's edit is not the
  /// next test's opening state.
  static void resetShared() => shared = FootingsProject();

  final List<FootingColumn> columns;
  final FootingsConfig config;

  FootingsDesign design() =>
      FootingsDesign(config, [for (final c in columns) c.toInput()]);

  /// The columns as the project file keeps them, and the reader that puts them
  /// back. Until this existed the footings lived in this one instance and
  /// nowhere else, so closing the app and opening it again handed the engineer
  /// the starter columns over his own building: the 3D drew pads he had not
  /// designed. The file is the project's, the starter rows are only what a
  /// project with no footings of its own opens on.
  List<Map<String, dynamic>> toJson() => [
    for (final c in columns)
      {
        'code': c.code,
        'type': c.type.code,
        'Pu': c.puKN,
        'b': c.columnBMm,
        'h': c.columnHMm,
        'Mx': c.mxKNm,
        'My': c.myKNm,
        'dowels': c.dowelCount,
      },
  ];

  /// Null when the project holds no readable list: a missing key is a project
  /// that never saved footings, and a broken one is not a design either. The
  /// caller decides what to open on; this never invents a column.
  static FootingsProject? fromJson(Object? raw) {
    if (raw == null) return null;
    Object? decoded;
    try {
      decoded = raw is String ? jsonDecode(raw) : raw;
    } catch (_) {
      return null;
    }
    if (decoded is! List || decoded.isEmpty) return null;
    final out = <FootingColumn>[];
    for (final e in decoded) {
      if (e is! Map) return null;
      final code = e['code'];
      final pu = e['Pu'];
      final b = e['b'];
      final h = e['h'];
      if (code is! String || pu is! num || b is! num || h is! num) return null;
      out.add(
        FootingColumn(
          code: code,
          type: FootingType.of((e['type'] as num?)?.toInt() ?? 1),
          puKN: pu.toDouble(),
          columnBMm: b.toDouble(),
          columnHMm: h.toDouble(),
          mxKNm: (e['Mx'] as num?)?.toDouble() ?? 0,
          myKNm: (e['My'] as num?)?.toDouble() ?? 0,
          dowelCount: (e['dowels'] as num?)?.toInt() ?? 8,
        ),
      );
    }
    return FootingsProject(columns: out);
  }

  void update(
    int index, {
    double? puKN,
    double? mxKNm,
    double? myKNm,
    double? columnBMm,
    double? columnHMm,
    int? dowelCount,
    FootingType? type,
  }) {
    final c = columns[index];
    if (puKN != null) c.puKN = puKN;
    if (mxKNm != null) c.mxKNm = mxKNm;
    if (myKNm != null) c.myKNm = myKNm;
    if (columnBMm != null) c.columnBMm = columnBMm;
    if (columnHMm != null) c.columnHMm = columnHMm;
    if (dowelCount != null) c.dowelCount = dowelCount;
    if (type != null) c.type = type;
  }

  /// A two-by-two grid: four interior columns, two edge, one corner, with the
  /// loads a residential floor of this size carries. Nothing here is a design;
  /// it is what the screen opens with so the engine has something to compute
  /// before the engineer has typed anything.
  static List<FootingColumn> starterColumns() => [
    FootingColumn(
      code: 'C1',
      type: FootingType.interior,
      puKN: 1500,
      columnBMm: 400,
      columnHMm: 400,
      mxKNm: 30,
      myKNm: 30,
    ),
    FootingColumn(
      code: 'C2',
      type: FootingType.interior,
      puKN: 1650,
      columnBMm: 400,
      columnHMm: 400,
      mxKNm: 35,
      myKNm: 28,
    ),
    FootingColumn(
      code: 'C3',
      type: FootingType.edge,
      puKN: 1100,
      columnBMm: 400,
      columnHMm: 400,
      mxKNm: 25,
      myKNm: 40,
    ),
    FootingColumn(
      code: 'C4',
      type: FootingType.corner,
      puKN: 800,
      columnBMm: 400,
      columnHMm: 400,
      mxKNm: 20,
      myKNm: 20,
      dowelCount: 6,
    ),
  ];
}
