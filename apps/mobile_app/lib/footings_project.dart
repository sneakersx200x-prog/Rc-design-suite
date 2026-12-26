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

import 'building_chain.dart';
import 'building_model.dart';
import 'column_engine.dart';
import 'footing_engine.dart';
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
    this.momentsFromFrame = false,
    this.puKnown = true,
    this.loadFromChain = false,
    this.serviceKN = 0,
  });

  final String code;
  FootingType type;
  double puKN;
  double columnBMm, columnHMm;
  double mxKNm, myKNm;
  int dowelCount;

  /// The column's axial load before the factors, from the service chain.
  ///
  /// The crack width is checked at service load. It is the same path as [puKN]
  /// with the floor's own weight instead of the design one, and zero means it
  /// has not been computed - which a check must say rather than design on.
  double serviceKN;

  /// Whether the load in this row is the chain's, or his.
  ///
  /// A row the model seeded says `true` and is rewritten from the chain every
  /// time the chain is read: the load is the building's, and a founding depth
  /// or a grade that moves the column's length moves it. A row he typed a load
  /// into says `false`, and stays his - the screen prints his number beside the
  /// chain's and lets him defend it.
  ///
  /// Absent in a stored project means `false`: a row that came back from the
  /// file is his, and a number he typed is never overwritten in silence.
  bool loadFromChain;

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

  /// Whether the two moments are the frame's: the joint moment the column
  /// design gives that column at its base. Not his number, so a redesign may
  /// refresh it, and not a zero, so the row must not call itself axial-only.
  bool momentsFromFrame;

  /// False when the row came from the model before the loads existed: the
  /// column is real and its code is real, and its axial load is not computed
  /// yet. The screen shows the row and says so, rather than hiding the column
  /// or printing a zero that reads as a load.
  bool puKnown;

  /// A row with a moment, from either source, is not an axial-only row.
  bool get hasMoments => momentsEntered || momentsFromFrame;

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
  /// [columnDesign] is the settled design the columns screen and the report
  /// print. With it, each row takes the section that design adopted for the
  /// bottom group and the joint moment the frame gives that column at its base:
  /// without it every footing is the model's one provisional 500 and every
  /// footing is concentric, which is a footing designed on less than it carries.
  /// A design that has not settled is not passed in at all - its moments come
  /// from sections it no longer adopts - and the rows then say the moments are
  /// missing instead of carrying a zero that reads like one.
  ///
  /// One design owns the section and the moment together. The frame's number
  /// reaches the row through this design's base moment and nowhere else: a
  /// second wiring for the same moment is how a footing drawing came to show a
  /// different column than the column screen for the same corner.
  factory FootingsProject.fromModel(
    BuildingModel model,
    BuildingChain chain, {
    ColumnsDesign? columnDesign,
    bool puKnown = true,
  }) {
    final rows = <FootingColumn>[];
    for (final c in model.columns) {
      // The floors' share once per floor, and the column's own weight once.
      // Summing every link and multiplying by the floors counts the column five
      // times: C1 came out at 1189.46 where the chain says 766.09, and every
      // footing was designed on a load a third larger than the column carries.
      final group = columnDesign == null
          ? null
          : _bottomGroup(columnDesign, '${c.id}-G1');
      final section = group == null || group.bMm <= 0
          ? model.columnSideM * 1000
          : group.bMm;
      // What the column carries at its base: every storey's own share that
      // stands on it, plus the column itself once. `arrivingAt` was the
      // one-floor question; on a building the answer is `baseLoadOf`, and it
      // is read where the row is built rather than held in a variable: a row
      // that reads the chain reads the chain it is given.
      rows.add(
        FootingColumn(
          code: c.id,
          type: switch (c.kind) {
            'corner' => FootingType.corner,
            'edge' => FootingType.edge,
            _ => FootingType.interior,
          },
          puKN: chain.baseLoadOf(c.id),
          columnBMm: section,
          columnHMm: group == null || group.hMm <= 0
              ? model.columnSideM * 1000
              : group.hMm,
          // The moment at the foundation, from the frame's own base moment: the
          // joint moment one floor up is not what the ground takes.
          mxKNm: group == null ? 0 : group.mxBaseKNm,
          myKNm: group == null ? 0 : group.myBaseKNm,
          puKnown: puKnown,
          momentsEntered: false,
          momentsFromFrame: group != null,
          loadFromChain: true,
          // The frame's own number for the same joint, kept beside the one
          // in use so the row can say when his is below it. It comes from
          // the same settled design: one design, one moment, two uses.
          frameMxKNm: group?.mxBaseKNm,
          frameMyKNm: group?.myBaseKNm,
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
        // And whether they are the frame's, which is not the same thing: a
        // derived moment is refreshed by a redesign, his is not.
        'frameMoments': c.momentsFromFrame,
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
          momentsFromFrame: (e['frameMoments'] as bool?) ?? false,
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
    // It also stops being the frame's: his number wins over the derived one.
    if (mxKNm != null || myKNm != null) {
      c.momentsEntered = true;
      c.momentsFromFrame = false;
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

/// The column design's row for one column and group, or null when the design
/// has none for it. The design numbers its rows 'C8-G1', the same code the
/// columns screen prints, so the footing and the column card name one member.
ColumnGroupResult? _bottomGroup(ColumnsDesign design, String code) {
  for (final g in design.groups) {
    if (g.code == code) return g;
  }
  return null;
}
