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

import 'building_model.dart';
import 'footing_engine.dart';
import 'load_chain.dart';

/// Where the axial load on a footing came from. Four states, and they are not
/// interchangeable: a footing designed on a number nobody can trace is the
/// defect this exists to prevent.
enum FootingLoadSource {
  /// Read from the project's load chain, which is computed from the geometry.
  chain,

  /// The engineer typed it over the chain's number. Both numbers stay visible.
  manualOverride,

  /// The chain has no path to this column, so the typed number is used and
  /// marked as not computed.
  noPath,
}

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
    this.chainPuKN,
    this.chainAsOf = '',
    this.manualOverride = false,
    List<String>? linkedColumnCodes,
    this.chainGap = '',
    this.momentsEntered = true,
  }) : linkedColumnCodes = linkedColumnCodes ?? <String>[];

  final String code;
  FootingType type;

  /// True while the two moments are the ones the model gave. False once the
  /// engineer types over them, and the card says so rather than printing a
  /// computed mark on a number that was not computed.
  bool momentsEntered;

  /// The value in the field. Used only when the chain does not govern.
  double puKN;
  double columnBMm, columnHMm;
  double mxKNm, myKNm;
  int dowelCount;

  /// The load the chain gives this column, kN. Null where the chain has no path
  /// to it - never zero, because zero is a load.
  double? chainPuKN;

  /// Which build or date of the chain the number came from, shown beside it.
  String chainAsOf;

  /// True once the engineer types over the chain's number.
  bool manualOverride;

  /// The column codes this footing carries, written by the engineer. A combined
  /// footing lists several. Nothing here is inferred from position, row order or
  /// a lookalike name: a wrong link is a footing carrying another column's load
  /// and nobody would notice.
  final List<String> linkedColumnCodes;

  /// The linked codes the chain could not reach. Non-empty means the sum is
  /// incomplete, and an incomplete sum is not used.
  String chainGap;

  /// No path first: a footing with no linked column, or one whose linked
  /// columns the chain cannot all reach, is noPath whatever the engineer typed.
  /// The typed number is then the only one there is, and it must not read as an
  /// override of a number that does not exist.
  FootingLoadSource get loadSource => chainPuKN == null
      ? FootingLoadSource.noPath
      : manualOverride
      ? FootingLoadSource.manualOverride
      : FootingLoadSource.chain;

  /// The linked codes as one line: «C1-G1 + C1-G2» for a combined footing.
  String get linkedLine =>
      linkedColumnCodes.isEmpty ? '' : linkedColumnCodes.join(' + ');

  /// The number the footing is designed on.
  double get effectivePuKN =>
      loadSource == FootingLoadSource.chain ? chainPuKN! : puKN;

  /// One line for the screen: the source, and the other number where there is
  /// one, so neither can hide.
  String get loadLine => switch (loadSource) {
    FootingLoadSource.chain =>
      'من سلسلة الأحمال${chainAsOf.isEmpty ? '' : ' — $chainAsOf'}'
          '${linkedColumnCodes.isEmpty ? '' : ' — ${linkedLine}'}',
    FootingLoadSource.manualOverride =>
      'manual override — السلسلة بتقول ${chainPuKN?.toStringAsFixed(0) ?? '—'} kN، '
          'والمصمم عليه ${puKN.toStringAsFixed(0)} kN',
    FootingLoadSource.noPath =>
      linkedColumnCodes.isEmpty
          ? 'no load path from the chain — مفيش عمود مربوط بالقاعدة، والرقم مكتوب بإيد '
                'ومش محسوب'
          : 'no load path from the chain — السلسلة مش واصلة لـ $chainGap '
                '(${linkedLine})، والمجموع ناقص فمش مستخدم',
  };

  FootingInput toInput() => FootingInput(
    code: code,
    type: type,
    puKN: effectivePuKN,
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
    this.seededFromModel = false,
  }) : columns = columns ?? starterColumns();

  /// True when the rows came from the model's own columns rather than from the
  /// starter example. The app seeds a project once and then leaves the list to
  /// him: a redesign must not overwrite a moment he typed. Not final: a list
  /// read back from the project file is his too, and the reader marks it.
  bool seededFromModel;

  /// One row per column the model actually has, carrying the load the load
  /// chain gives that column.
  ///
  /// This is the fix for the defect the chain found: the footings screen used
  /// to open on four example rows with typed loads (C1 1500 kN for a column the
  /// chain says carries 481.99), and a footing designed on an example is a
  /// footing designed on the wrong number. The moments are not known here, so
  /// the rows are marked as not having them instead of carrying a zero that
  /// reads like one.
  factory FootingsProject.fromModel(BuildingModel model, LoadChain chain) {
    final rows = <FootingColumn>[];
    for (final c in model.columns) {
      final perFloor = chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN);
      rows.add(
        FootingColumn(
          code: c.id,
          type: switch (c.kind) {
            'corner' => FootingType.corner,
            'edge' => FootingType.edge,
            _ => FootingType.interior,
          },
          puKN: perFloor * model.floors,
          columnBMm: model.columnSideM * 1000,
          columnHMm: model.columnSideM * 1000,
          mxKNm: 0,
          myKNm: 0,
          momentsEntered: false,
        ),
      );
    }
    return FootingsProject(columns: rows, seededFromModel: true);
  }

  /// The project the app is working on. One instance, so a column the engineer
  /// edits on the footings screen is the same column the schedules and the
  /// report design from - a second copy would let the two disagree without
  /// either of them saying so.
  static FootingsProject shared = FootingsProject();

  /// Back to the starter columns. Tests use it so one test's edit is not the
  /// next test's opening state.
  static void resetShared() => shared = FootingsProject();

  final List<FootingColumn> columns;

  /// The config the design runs on. Mutable so the exposure class he picks on
  /// the screen reaches the engine, instead of living only on the screen.
  FootingsConfig config;

  /// The exposure class from Table 4-11, and the cover that follows from it.
  void setExposure(int exposureClass) {
    config = _copyConfig(exposureClass: exposureClass);
  }

  FootingsConfig _copyConfig({int? exposureClass}) {
    return FootingsConfig(
      qAllow: config.qAllow,
      soilDensity: config.soilDensity,
      foundingDepth: config.foundingDepth,
      assumedThicknessM: config.assumedThicknessM,
      minThicknessMm: config.minThicknessMm,
      leanThicknessMm: config.leanThicknessMm,
      workingSpaceM: config.workingSpaceM,
      concreteDensity: config.concreteDensity,
      exposureClass: exposureClass ?? config.exposureClass,
      coverOverrideMm: config.coverOverrideMm,
      columnBarMm: config.columnBarMm,
      footingBarMm: config.footingBarMm,
      dowelCompressionFactor: config.dowelCompressionFactor,
      dowelTensionFactor: config.dowelTensionFactor,
      slabK: config.slabK,
      muMinPlain: config.muMinPlain,
      muMinDeformed: config.muMinDeformed,
      maxSizeM: config.maxSizeM,
      fcu: config.fcu,
      fy: config.fy,
      betaInterior: config.betaInterior,
      betaEdge: config.betaEdge,
      betaCorner: config.betaCorner,
      gammaC: config.gammaC,
      serviceRatio: config.serviceRatio,
      minThicknessStep: config.minThicknessStep,
      iterateSizing: config.iterateSizing,
    );
  }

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
        // Whether the two moments are his. A row saved without this flag would
        // come back claiming a zero moment it never had.
        'moments': c.momentsEntered,
        'dowels': c.dowelCount,
        'manualOverride': c.manualOverride,
        'linkedColumns': c.linkedColumnCodes,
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
          manualOverride: e['manualOverride'] == true,
          linkedColumnCodes: (e['linkedColumns'] as List?)
              ?.whereType<String>()
              .toList(),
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
    if (puKN != null) {
      c.puKN = puKN;
      // Typing over the chain's number is an override, and it is said out loud
      // rather than applied quietly.
      // A column the chain cannot reach stays noPath: there is no number to
      // override, so the typed value must not read as one.
      c.manualOverride =
          c.chainPuKN != null && (puKN - c.chainPuKN!).abs() > 1e-9;
    }
    if (mxKNm != null) c.mxKNm = mxKNm;
    if (myKNm != null) c.myKNm = myKNm;
    if (columnBMm != null) c.columnBMm = columnBMm;
    if (columnHMm != null) c.columnHMm = columnHMm;
    if (dowelCount != null) c.dowelCount = dowelCount;
    if (type != null) c.type = type;
    // A moment he types is his, and the row stops calling itself axial only.
    if (mxKNm != null || myKNm != null) c.momentsEntered = true;
  }

  /// Take the axial loads from the project's load chain.
  ///
  /// [reader] returns null for a column the chain cannot reach; those columns
  /// keep their typed number and are marked noPath, never zero and never
  /// silently. A column the engineer has overridden keeps the override: the
  /// chain's number is recorded beside it so both are visible, but the design
  /// stays on what he typed until he clears it.
  ///
  /// Returns how many columns the chain answered.
  int applyChain(LoadChainReader reader, {String asOf = ''}) {
    var matched = 0;
    for (final c in columns) {
      if (c.linkedColumnCodes.isEmpty) {
        c.chainPuKN = null;
        c.chainGap = '';
        continue;
      }
      final missing = <String>[];
      var sum = 0.0;
      for (final code in c.linkedColumnCodes) {
        final load = reader.factoredAxialKN(code);
        if (load == null) {
          missing.add(code);
        } else {
          sum += load;
        }
      }
      if (missing.isNotEmpty) {
        // A sum over part of a combined footing understates the load, so it is
        // not used at all: the footing reads noPath and names the codes.
        c.chainPuKN = null;
        c.chainGap = missing.join(' + ');
        continue;
      }
      matched++;
      c.chainPuKN = sum;
      c.chainGap = '';
      c.chainAsOf = asOf;
    }
    return matched;
  }

  /// Link a footing to the column codes it carries. The engineer types these;
  /// nothing derives them.
  void link(int index, List<String> codes) {
    final c = columns[index];
    c.linkedColumnCodes
      ..clear()
      ..addAll(codes.where((e) => e.trim().isNotEmpty).map((e) => e.trim()));
    // A new link invalidates the number that came from the old one.
    c.chainPuKN = null;
    c.chainGap = '';
  }

  /// Drop every override, so the design returns to the chain.
  void clearOverrides() {
    for (final c in columns) {
      if (c.chainPuKN != null) c.manualOverride = false;
    }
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

/// What the footings need from the load chain, and nothing more.
///
/// The chain owns the geometry and the loads; the footings only ask one
/// question per column - the factored axial load at the base, kN - and who
/// answered it. An implementation that cannot reach a column returns null, not
/// zero: a column with no load path is a gap to be shown, not a footing with no
/// load.
abstract class LoadChainReader {
  /// The factored axial load at the top of the footing for one physical column,
  /// already summed over the storeys. The chain aggregates; the footings never
  /// add storeys up, because a missed storey is a silent understatement.
  ///
  /// Null where the chain cannot reach the column - never zero.
  double? factoredAxialKN(String columnCode);

  /// Which build or date of the chain is answering, printed beside the number.
  String get asOf;
}

/// The chain that answers nothing: the state before the chain is wired, and the
/// state in a test that does not build one. Every column reads noPath.
class EmptyLoadChain implements LoadChainReader {
  const EmptyLoadChain();

  @override
  double? factoredAxialKN(String columnCode) => null;

  @override
  String get asOf => '';
}
