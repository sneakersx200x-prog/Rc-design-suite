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
import 'column_engine.dart';
import 'footing_engine.dart';
import 'load_chain.dart';
import 'loads_engine.dart';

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
    this.momentsEntered = true,
    this.frameMxKNm,
    this.frameMyKNm,
  });

  final String code;
  FootingType type;
  double puKN;
  double columnBMm, columnHMm;
  double mxKNm, myKNm;
  int dowelCount;

  /// Whether the two moments are his numbers. A row the app made from the
  /// model's own columns carries the chain's axial load and no moment, and it
  /// says so: the footing is then designed for the axial load alone and the
  /// screen calls it what it is. Zero is a moment; "not entered" is not.
  bool momentsEntered;

  /// The moment the frame analysis produced for the storey this footing is
  /// under, or null when no analysis ran. It is held beside the value in use,
  /// not instead of it: the field stays his to type, and the screen prints
  /// this number next to it with the difference.
  double? frameMxKNm;
  double? frameMyKNm;

  /// True when a moment in use is below the frame's for that axis.
  ///
  /// A footing designed on less than the frame gave it is a footing sized for
  /// a load the building does not have. The row carries REVIEW and says both
  /// numbers; it does not quietly redesign on the frame's value, because the
  /// number he typed may be right for a reason the app does not know (a
  /// basement wall, a tied footing) and it is his to defend.
  bool get momentBelowFrame {
    if (!momentsEntered) return false;
    final fx = frameMxKNm, fy = frameMyKNm;
    const tol = 0.05; // kNm: a printed rounding is not a reduction
    if (fx != null && mxKNm < fx - tol) return true;
    if (fy != null && myKNm < fy - tol) return true;
    return false;
  }

  /// The moment in use minus the frame's, for the axis that is below it, or
  /// null when neither is.
  String? get momentDifferenceText {
    if (!momentBelowFrame) return null;
    final parts = <String>[];
    final fx = frameMxKNm, fy = frameMyKNm;
    if (fx != null && mxKNm < fx - 0.05) {
      parts.add('Mx ${mxKNm.toStringAsFixed(1)} / ${fx.toStringAsFixed(1)}');
    }
    if (fy != null && myKNm < fy - 0.05) {
      parts.add('My ${myKNm.toStringAsFixed(1)} / ${fy.toStringAsFixed(1)}');
    }
    return parts.join(' · ');
  }

  FootingInput toInput() => FootingInput(
    code: code,
    type: type,
    puKN: puKN,
    columnBMm: columnBMm,
    columnHMm: columnHMm,
    mxKNm: mxKNm,
    myKNm: myKNm,
    dowelCount: dowelCount,
    frameMxKNm: frameMxKNm,
    frameMyKNm: frameMyKNm,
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
  /// footing designed on the wrong number.
  ///
  /// The moment comes from the analysis when there is one. [frameMoments] is
  /// the frame's first-storey moment for each column, and the row starts on it:
  /// a footing designed on a zero because nobody had typed a moment is a
  /// footing sized for a building with no frame, and the engine has the number.
  /// Where the map has no entry - no analysis ran, or the analysis refused that
  /// column - the row is marked as not having a moment instead of carrying a
  /// zero that reads like one.
  factory FootingsProject.fromModel(
    BuildingModel model,
    LoadChain chain, {
    Map<String, ({double? mx, double? my})> frameMoments = const {},
  }) {
    final rows = <FootingColumn>[];
    for (final c in model.columns) {
      final perFloor = chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN);
      final frame = frameMoments[c.id];
      final hasFrame = frame?.mx != null || frame?.my != null;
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
          // The analysis value is the starting value, not a suggestion beside
          // an empty box: the footing the screen opens on is the one the frame
          // asks for. Both numbers are kept, so the row can show the frame's
          // beside whatever he types over it.
          mxKNm: frame?.mx ?? 0,
          myKNm: frame?.my ?? 0,
          momentsEntered: hasFrame,
          frameMxKNm: frame?.mx,
          frameMyKNm: frame?.my,
        ),
      );
    }
    return FootingsProject(columns: rows, seededFromModel: true);
  }

  /// The frame's moment at the base of the first storey: the storey a
  /// ground-floor footing sits under.
  ///
  /// The storey lists run bottom first, so the base joint is the first entry.
  /// It is named here rather than indexed at the call site, and it is
  /// explicitly *not* "whatever index the caller happens to hold": a footing
  /// under a basement wall is not the first storey, and taking its number from
  /// the first entry would be a different footing's moment. Such a case needs
  /// its own storey index and has none here.
  static double? firstStoreyFrameMoment(List<double> byStorey) =>
      byStorey.isEmpty ? null : byStorey.first;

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

  /// Which cover rule the design follows. Off is his workbook's rule and the
  /// default; on is the corrected Table 4-13 reading. The choice is his, and it
  /// is held with the project so the sheet and the screen stay on one rule.
  /// The allowable bearing pressure from the soil report, kN/m². Null when the
  /// project has not entered one; the screen then refuses, because the only
  /// default the app could use is table (3-16), which the number register
  /// refuses.
  /// The sheet's three assumptions, as fields rather than constants.
  ///
  /// They were engine defaults equal to his workbook's values - 0.30 m of
  /// working space, 100 mm of blinding, 0.60 m of assumed thickness - which is
  /// worse than a wrong default: the numbers are right today by coincidence, so
  /// nothing ever reports the gap. A visible assumption he can change is the
  /// right state; a forced entry would make him retype his own sheet on every
  /// project, so the fields start at the sheet's values.
  void setWorkingSpace(double metres) {
    config = _copyConfig(workingSpaceM: metres);
  }

  void setLeanThickness(double mm) {
    config = _copyConfig(leanThicknessMm: mm);
  }

  /// The thickness the net allowable pressure is computed on. It is an
  /// assumption, not the designed thickness, and the screen says so in his own
  /// words from the sheet: «مفترض لحساب الوزن».
  void setAssumedThickness(double metres) {
    config = _copyConfig(assumedThicknessM: metres);
  }

  /// The founding depth below ground, m. An input, not a default: the
  /// overburden and the excavation both scale with it.
  void setFoundingDepth(double? metres) {
    config = _copyConfig(foundingDepth: metres);
  }

  void setAllowableBearing(double? kpa) {
    config = FootingsConfig(
      qAllow: kpa,
      soilDensity: config.soilDensity,
      foundingDepth: config.foundingDepth,
      assumedThicknessM: config.assumedThicknessM,
      minThicknessMm: config.minThicknessMm,
      leanThicknessMm: config.leanThicknessMm,
      workingSpaceM: config.workingSpaceM,
      concreteDensity: config.concreteDensity,
      exposureClass: config.exposureClass,
      coverOverrideMm: config.coverOverrideMm,
      correctedCover: config.correctedCover,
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
      serviceRatioCapped: config.serviceRatioCapped,
      minThicknessStep: config.minThicknessStep,
      iterateSizing: config.iterateSizing,
    );
  }

  /// The service-to-factored ratio, from the project's own loads.
  ///
  /// The sheet computes it: `Footings!B9 = MIN(Tables!C101, Loads!C32 /
  /// Loads!C35)`. The app carried the value that division gave on one project
  /// as a constant, which is right until the dead/live split changes.
  void setServiceRatio(ServiceRatio? r) {
    // Null clears it. It used to return on null, which kept the last ratio the
    // screen had seen - so a project whose loads were emptied went on dividing
    // by a split nobody could see any more.
    if (r == null) {
      if (config.serviceRatio == null) return;
      config = _copyConfig(clearServiceRatio: true);
      return;
    }
    if (config.serviceRatio != null &&
        (config.serviceRatio! - r.ratio).abs() < 1e-12 &&
        config.serviceRatioCapped == r.capped) {
      return;
    }
    config = _copyConfig(serviceRatio: r.ratio, serviceRatioCapped: r.capped);
  }

  /// The grades the footings are designed on, from the project's own materials.
  /// They are not the code - 30 and 400 were one project's grades - so they are
  /// kept with the project, and the design refuses while either is absent.
  void setMaterials({double? fcu, double? fy}) {
    if (config.fcu == fcu && config.fy == fy) return;
    config = _copyConfig(fcu: fcu, fy: fy, clearMaterials: true);
  }

  void setCorrectedCover(bool corrected) {
    config = _copyConfig(correctedCover: corrected);
  }

  FootingsConfig _copyConfig({
    int? exposureClass,
    bool? correctedCover,
    double? serviceRatio,
    bool? serviceRatioCapped,
    bool clearServiceRatio = false,
    double? fcu,
    double? fy,
    bool clearMaterials = false,
    double? assumedThicknessM,
    double? leanThicknessMm,
    double? workingSpaceM,
    double? foundingDepth,
  }) {
    return FootingsConfig(
      qAllow: config.qAllow,
      soilDensity: config.soilDensity,
      foundingDepth: foundingDepth ?? config.foundingDepth,
      assumedThicknessM: assumedThicknessM ?? config.assumedThicknessM,
      minThicknessMm: config.minThicknessMm,
      leanThicknessMm: leanThicknessMm ?? config.leanThicknessMm,
      workingSpaceM: workingSpaceM ?? config.workingSpaceM,
      concreteDensity: config.concreteDensity,
      exposureClass: exposureClass ?? config.exposureClass,
      coverOverrideMm: config.coverOverrideMm,
      correctedCover: correctedCover ?? config.correctedCover,
      columnBarMm: config.columnBarMm,
      footingBarMm: config.footingBarMm,
      dowelCompressionFactor: config.dowelCompressionFactor,
      dowelTensionFactor: config.dowelTensionFactor,
      slabK: config.slabK,
      muMinPlain: config.muMinPlain,
      muMinDeformed: config.muMinDeformed,
      maxSizeM: config.maxSizeM,
      fcu: clearMaterials ? fcu : (fcu ?? config.fcu),
      fy: clearMaterials ? fy : (fy ?? config.fy),
      betaInterior: config.betaInterior,
      betaEdge: config.betaEdge,
      betaCorner: config.betaCorner,
      gammaC: config.gammaC,
      serviceRatio: clearServiceRatio
          ? serviceRatio
          : (serviceRatio ?? config.serviceRatio),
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
      },
  ];

  /// The inputs the engineer set on the footings screen, kept with the project.
  ///
  /// Only the ones that are his. The rest of FootingsConfig - the dowel factors,
  /// the gammas and betas, the mu minimums, the 40 and 50 phi of cl. 4-2-5-1 - is
  /// the code, and a project file that froze them would keep an old reading after
  /// the code was corrected. His soil, his exposure, his bars and his loads'
  /// service ratio are not the code, and until this existed they died with the
  /// screen: he set an allowable bearing, saved, reopened, and the design refused
  /// because the value was gone.
  Map<String, dynamic> configJson() => {
    'qAllow': config.qAllow,
    'foundingDepth': config.foundingDepth,
    'exposureClass': config.exposureClass,
    'coverOverrideMm': config.coverOverrideMm,
    'correctedCover': config.correctedCover,
    'columnBarMm': config.columnBarMm,
    'footingBarMm': config.footingBarMm,
    'serviceRatio': config.serviceRatio,
    'serviceRatioCapped': config.serviceRatioCapped,
    // The grades are the project's, not the code's: a project designed on C40
    // and 500-grade steel that comes back on the engine's 30/400 is a footing
    // for another building, and nothing on the screen would say so.
    'fcu': config.fcu,
    'fy': config.fy,
  };

  static FootingsConfig _configFromJson(Object? raw) {
    const base = FootingsConfig();
    if (raw is! Map) return base;
    return FootingsConfig(
      qAllow: (raw['qAllow'] as num?)?.toDouble(),
      foundingDepth: (raw['foundingDepth'] as num?)?.toDouble(),
      exposureClass:
          (raw['exposureClass'] as num?)?.toInt() ?? base.exposureClass,
      coverOverrideMm: (raw['coverOverrideMm'] as num?)?.toDouble(),
      correctedCover: raw['correctedCover'] as bool? ?? base.correctedCover,
      columnBarMm: (raw['columnBarMm'] as num?)?.toDouble() ?? base.columnBarMm,
      footingBarMm:
          (raw['footingBarMm'] as num?)?.toDouble() ?? base.footingBarMm,
      serviceRatio: (raw['serviceRatio'] as num?)?.toDouble(),
      serviceRatioCapped:
          raw['serviceRatioCapped'] as bool? ?? base.serviceRatioCapped,
      fcu: (raw['fcu'] as num?)?.toDouble(),
      fy: (raw['fy'] as num?)?.toDouble(),
    );
  }

  /// The columns and the inputs together, as the project file keeps them.
  Map<String, dynamic> toProjectJson() => {
    'list': toJson(),
    'config': configJson(),
  };

  /// Reads either shape: this map, or the bare list older projects hold. A
  /// project saved before the inputs were kept comes back with no allowable
  /// bearing, which makes the design refuse and say so - it must not come back
  /// with a number nobody entered.
  static FootingsProject? fromProjectJson(Object? raw) {
    if (raw == null) return null;
    Object? decoded;
    try {
      decoded = raw is String ? jsonDecode(raw) : raw;
    } catch (_) {
      return null;
    }
    if (decoded is Map) {
      final out = fromJson(decoded['list']);
      if (out == null) return null;
      out.config = _configFromJson(decoded['config']);
      return out;
    }
    return fromJson(decoded);
  }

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
          // Absent means the file predates the flag, and its moments were
          // typed by him: that is what the old screen only let him do.
          momentsEntered: (e['moments'] as bool?) ?? true,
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
    // A moment he types is his, and the row stops calling itself axial only.
    if (mxKNm != null || myKNm != null) c.momentsEntered = true;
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

/// The frame's first-storey moment for each column, by column id, in the shape
/// [FootingsProject.fromModel] takes.
///
/// One entry per location, read from its bottom group only: the footing sits
/// under the first storey, and a group higher up carries a different joint's
/// moment. A column the analysis did not reach gets no entry, so its footing
/// row opens with no moment rather than with a zero.
Map<String, ({double? mx, double? my})> frameBaseMomentsFromDesign(
  ColumnsDesign design,
) {
  final out = <String, ({double? mx, double? my})>{};
  for (final g in design.groups) {
    if (g.group != 1) continue;
    final cut = g.code.lastIndexOf('-');
    final id = cut <= 0 ? g.code : g.code.substring(0, cut);
    out[id] = (
      mx: FootingsProject.firstStoreyFrameMoment(g.mxByStoreyKNm),
      my: FootingsProject.firstStoreyFrameMoment(g.myByStoreyKNm),
    );
  }
  return out;
}
