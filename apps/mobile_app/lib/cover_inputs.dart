// Concrete cover, one value per element family, the fire check each one
// carries, and the two routes the code allows to close a gap.
//
// His Inputs sheet carries the four covers and they are the defaults here:
// slab 20 mm (Inputs C32), beam 25 (C33), column 25 (C34), footing 50 (C35).
// He types them; the app never raises one to make a check pass.
//
// The fire period is two hours, which he set. At two hours, from the 2025 print:
//   slabs    cover 25 mm, thickness 100 mm   (جدول ٢-٢٥, p 2-39)
//   beams    cover 30 mm, width at least 180 continuous or 250 simply supported
//                                            (جدول ٢-٢٦, p 2-39)
//   columns  cover 40 mm, least dimension 250 with carbonate or medium-weight
//            aggregate, 300 with siliceous (جدول ٢-٢٨, p 2-41)
//   footings no fire table applies
// Cover is measured to the outside of the links, not to the main bar.
//
// The note on p 2-41 to 2-42 gives the second route: a plaster layer counts as
// additional equivalent cover at 0.6 of its thickness for cement mortar, capped
// at 25 mm for lightweight insulating plaster. So 25 mm of concrete plus 25 mm
// of cement plaster reaches the 40 mm the column table asks for.

enum PlasterType {
  none,
  cementMortar,
  lightweightInsulating;

  String get label => switch (this) {
    PlasterType.none => 'no plaster',
    PlasterType.cementMortar => 'cement mortar',
    PlasterType.lightweightInsulating => 'lightweight insulating',
  };
}

enum AggregateType {
  carbonate,
  siliceous,
  mediumWeight;

  String get label => switch (this) {
    AggregateType.carbonate => 'carbonate',
    AggregateType.siliceous => 'siliceous',
    AggregateType.mediumWeight => 'medium weight',
  };

  /// The same three types in the interface's own language. The fire tables name
  /// them in Arabic, so a card titled 'carbonate' beside a row of «كربوناتي»
  /// reads as two different things.
  String get labelAr => switch (this) {
    AggregateType.carbonate => 'كربوناتي',
    AggregateType.siliceous => 'سيليسي',
    AggregateType.mediumWeight => 'متوسط الوزن',
  };
}

/// The exposure classes of Tables 2-1 to 2-3, with the cover range each one
/// prints. The ranges are the note's own, in mm, with the bracket for the more
/// severe condition of the pair. The class does not pick a number here: the
/// tables print a range per class and condition, so the value the check uses is
/// the one the user reads off the table for this member.
enum ExposureClass {
  carbonation('carbonation', '20 to 40 (50) mm'),
  chlorides('chlorides', '45 (55) to 60 (70) mm'),
  seawater('seawater', '45 (55) to 60 (70) mm'),
  sulphates('sulphates', '45 (55) to 60 (70) mm');

  const ExposureClass(this.label, this.printedRange);
  final String label;
  final String printedRange;
}

class CoverField {
  const CoverField({
    required this.key,
    required this.label,
    required this.mm,
    required this.fireMinimumMm,
    required this.table,
    required this.absoluteMinimumMm,
    required this.sourceCell,
    this.durabilityMinimumMm = 0,
    this.fireValueTranscribed = true,
    this.tableName = '',
    this.plasterMm = 0,
    this.plasterType = PlasterType.none,
    this.aggregate = AggregateType.carbonate,
    // The app's own two hours, for a member built with no project behind it.
    // The project's path passes its period, or null when it set none.
    this.fireHours = CoverInputs.firePeriodHours,
    this.exposure,
  });

  final String key;
  final String label;

  /// What he typed, in mm, measured to the outside of the links.
  final double mm;
  final double plasterMm;
  final PlasterType plasterType;

  /// The cover the table asks for at two hours. Zero means no fire table
  /// applies and no fire verdict is claimed.
  final double fireMinimumMm;
  final String table;

  /// The table's own name, kept out of the running sentence: a mixed
  /// Arabic-and-Latin line breaks inside the name, and the name is the one part
  /// that must stay whole.
  final String tableName;
  final double absoluteMinimumMm;

  /// The aggregate the fire row was read for, and the fire period. The slab
  /// table's cover is not one number for every aggregate: at two hours a
  /// siliceous slab asks 30 mm where the others ask 25, so a row that printed
  /// one number for both would be wrong for half the buildings.
  final AggregateType aggregate;
  final double? fireHours;

  /// The exposure class the durability value was read for, when one has been.
  final ExposureClass? exposure;

  /// The durability cover from Tables 2-1 to 2-3 for this member's exposure
  /// class. Zero means the user has not read one off the table yet, and then no
  /// durability verdict is claimed rather than a guessed one.
  final double durabilityMinimumMm;

  /// False where the fire row for this element at this period is not
  /// transcribed, so no fire value is claimed.
  final bool fireValueTranscribed;

  /// The workbook cell this default came from, printed on the card so the
  /// binding is visible rather than claimed.
  final String sourceCell;

  bool get fireApplies => fireMinimumMm > 0;

  /// The equivalent cover the plaster adds, per the note: 0.6 of its thickness
  /// for cement mortar, capped at 25 mm for lightweight insulating plaster.
  double get plasterEquivalentMm => switch (plasterType) {
    PlasterType.none => 0,
    PlasterType.cementMortar => 0.6 * plasterMm,
    PlasterType.lightweightInsulating =>
      (0.6 * plasterMm).clamp(0, 25).toDouble(),
  };

  double get effectiveCoverMm => mm + plasterEquivalentMm;

  /// The cover that governs: the fire value and the durability value both have
  /// to be met, so the requirement is the greater of the two.
  double get governingCoverMm {
    final fire = fireApplies ? fireMinimumMm : 0.0;
    return fire > durabilityMinimumMm ? fire : durabilityMinimumMm;
  }

  bool get durabilitySet => durabilityMinimumMm > 0;
  bool get durabilityGoverns =>
      durabilitySet &&
      durabilityMinimumMm >= (fireApplies ? fireMinimumMm : 0.0);

  /// Note (أ) on p 2-41: where the cover outside the links exceeds 40 mm the
  /// cover may separate, and precautions are required, such as a plaster layer
  /// with a reduced cover or an added mesh 20 mm from the face.
  bool get meshRuleTriggered => governingCoverMm > 40;

  bool get meetsOnPlainCover => fireApplies && mm >= fireMinimumMm;
  bool get meetsWithPlaster =>
      fireApplies && !meetsOnPlainCover && effectiveCoverMm >= fireMinimumMm;
  bool get belowFireMinimum =>
      fireApplies && !meetsOnPlainCover && !meetsWithPlaster;
  bool get belowAbsoluteMinimum => mm < absoluteMinimumMm;
}

/// The three answers a thickness table can give: within, below, or nothing to
/// compare because the print carries no row for this period.
enum SlabThicknessState { within, below, notComputed }

class CoverInputs {
  const CoverInputs({
    this.slabMm = 20,
    this.beamMm = 25,
    this.columnMm = 25,
    this.footingMm = 50,
    this.slabPlasterMm = 0,
    this.beamPlasterMm = 0,
    this.columnPlasterMm = 0,
    this.footingPlasterMm = 0,
    this.slabPlasterType = PlasterType.none,
    this.beamPlasterType = PlasterType.none,
    this.columnPlasterType = PlasterType.none,
    this.footingPlasterType = PlasterType.none,
    this.aggregate = AggregateType.carbonate,
    this.aggregateSizeMm = 20,
    this.beamContinuous = true,
    this.beamWidthMm = 250,
    this.columnLeastDimensionMm = 300,
    this.slabThicknessMm = 140,
    this.exposure = ExposureClass.carbonation,
    this.durabilityCoverMm = 0,
    // The app's own two hours for a building with no project behind it; the
    // project's path passes its period, or null when it set none.
    this.fireHours = firePeriodHours,
    this.prestressed = false,
    this.fireProtectivePaint = false,
  });

  final double slabMm, beamMm, columnMm, footingMm;
  final double slabPlasterMm, beamPlasterMm, columnPlasterMm, footingPlasterMm;
  final PlasterType slabPlasterType,
      beamPlasterType,
      columnPlasterType,
      footingPlasterType;

  /// Columns: the aggregate moves the minimum least dimension, not the cover.
  final AggregateType aggregate;

  /// The maximum aggregate size, mm. Nothing reads it yet: the minimum clear
  /// bar spacing check (7-3-3-1) needs it and is not built, so the input is in
  /// place and unread rather than the check being built on a guessed 20.
  final double aggregateSizeMm;

  /// Beams: continuity and width are part of the table's own conditions.
  final bool beamContinuous;
  final double beamWidthMm;

  final double columnLeastDimensionMm;
  final double slabThicknessMm;

  /// Tables 2-1 to 2-3: the class selects which range applies, and
  /// [durabilityCoverMm] is the value read off that table for this member.
  /// Zero means it has not been read yet.
  final ExposureClass exposure;
  final double durabilityCoverMm;

  /// The period the fire rows are checked at. Two hours is his default.
  final double? fireHours;

  /// Prestressed members have their own rows, in the lower block of Table 2-5
  /// and in Table 2-7 on p 2-40. None of them is transcribed, so a prestressed
  /// member claims no fire verdict rather than borrowing the reinforced rows.
  final bool prestressed;

  /// Fire-protective paint is allowed by note 3 only subject to tests, with no
  /// tabulated figure, so it is recorded as an input and never computed as a
  /// reduction of the cover.
  final bool fireProtectivePaint;

  static const double firePeriodHours = 2;

  List<CoverField> get fields => [
    CoverField(
      key: 'slab',
      aggregate: aggregate,
      fireHours: fireHours,
      exposure: exposure,
      sourceCell: 'Inputs!C32',
      label: 'Slab cover',
      mm: slabMm,
      plasterMm: slabPlasterMm,
      plasterType: slabPlasterType,
      fireMinimumMm: _slabFireCoverMm,
      fireValueTranscribed: _slabFireCoverMm > 0,
      durabilityMinimumMm: durabilityCoverMm,
      table: _slabTableText,
      tableName: _slabTableName,
      absoluteMinimumMm: 15,
    ),
    CoverField(
      key: 'beam',
      aggregate: aggregate,
      fireHours: fireHours,
      exposure: exposure,
      sourceCell: 'Inputs!C33',
      label: 'Beam cover',
      mm: beamMm,
      plasterMm: beamPlasterMm,
      plasterType: beamPlasterType,
      fireMinimumMm: _beamFireCoverMm,
      fireValueTranscribed: _beamFireCoverMm > 0,
      durabilityMinimumMm: durabilityCoverMm,
      table: _beamTableText,
      tableName: _beamTableName,
      absoluteMinimumMm: 20,
    ),
    CoverField(
      key: 'column',
      aggregate: aggregate,
      fireHours: fireHours,
      exposure: exposure,
      sourceCell: 'Inputs!C34',
      label: 'Column cover',
      mm: columnMm,
      plasterMm: columnPlasterMm,
      plasterType: columnPlasterType,
      fireMinimumMm: _columnFireCoverMm,
      fireValueTranscribed: _columnFireCoverMm > 0,
      durabilityMinimumMm: durabilityCoverMm,
      table: _columnTableText,
      tableName: _columnTableName,
      absoluteMinimumMm: 20,
    ),
    CoverField(
      key: 'footing',
      aggregate: aggregate,
      fireHours: fireHours,
      exposure: exposure,
      sourceCell: 'Inputs!C35',
      label: 'Footing cover',
      mm: footingMm,
      plasterMm: footingPlasterMm,
      plasterType: footingPlasterType,
      fireMinimumMm: 0,
      fireValueTranscribed: false,
      durabilityMinimumMm: durabilityCoverMm,
      table: 'no fire table applies to a footing',
      absoluteMinimumMm: 40,
    ),
  ];

  /// The period as the tables print it: 2 h, not 2.0 h.
  /// The period as it is printed, or the words for a project that has set
  /// none. A project with no period is not a two-hour building: a fire row is
  /// read at a period, and no period means no row applies and no fire verdict
  /// is claimed - never the app's own two hours standing in for his.
  String get periodText {
    final h = fireHours;
    if (h == null) return 'no period set';
    return h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
  }

  // The fire rows, by period. Only the rows that were read off the print are
  // here; where a row is not transcribed the value is zero and the card claims
  // no fire verdict for that element rather than borrowing another row.
  //
  // جدول ٢-٢٥ (slab, p 2-39): 100 mm of thickness covers 1 h, 1.5 h and 2 h,
  // 150 mm covers 3 h and 4 h. Only the 2 h cover row is transcribed.
  //
  // The cover is not one number for every aggregate. جدول ٢-٢٥ prints 30 mm at
  // 2 h for a siliceous aggregate where the other aggregates take 25, and the
  // note on p 2-38 says the same in words: 30 mm on slabs and beams is good
  // protection up to two hours. The row reads the aggregate, so a siliceous
  // slab at 2 h asks 30 and not 25.
  double get _slabFireCoverMm {
    if (fireHours != 2) return 0;
    return aggregate == AggregateType.siliceous ? 30 : 25;
  }

  // جدول ٢-٢٦ (beam, p 2-39): the 2 h row asks 30 mm, at a width of at least
  // 180 continuous or 250 simply supported. The 120 mm width row's 2 h cell is
  // a dash, so no cover reaches 2 h at that width.
  double get _beamFireCoverMm =>
      fireHours == 2 && !beamTwoHourImpossible ? 30 : 0;

  // جدول ٢-٢٨ (column, p 2-41): read whole on p.2-41 (PDF 69, footer «٤١-٢»).
  // 20 at 30 min, 25 at 1 h, 35 at 1.5 h, 40 at 2 h, 45 at 3 h, 50 at 4 h.
  // The cover row is one row for every aggregate: the aggregate grades the
  // column's least dimension, not its cover.
  double get _columnFireCoverMm => switch (fireHours) {
    null => 0,
    0.5 => 20,
    1 => 25,
    1.5 => 35,
    2 => 40,
    3 => 45,
    4 => 50,
    _ => 0,
  };

  String get _slabTableText => fireHours == null
      ? 'no fire period is set in the project, so no cover row applies'
      : fireHours == 2
      ? 'cl 2-4-4-3-2-1, $periodText h'
      : 'no cover row is transcribed for $periodText h';

  String get _slabTableName => '\u2068جدول 2-25\u2069';

  String get _beamTableText => fireHours == null
      ? 'no fire period is set in the project, so no cover row applies'
      : beamTwoHourImpossible
      ? 'cl 2-4-4-3-2-2, 2 h: the 120 mm width row prints a dash at 2 h'
      : fireHours == 2
      ? 'cl 2-4-4-3-2-2, $periodText h'
      : 'no cover row is transcribed for $periodText h';

  String get _beamTableName => '\u2068جدول 2-26\u2069';

  String get _columnTableText => switch (fireHours) {
    null => 'no fire period is set in the project, so no cover row applies',
    0.5 || 1 || 1.5 || 2 || 3 || 4 => 'cl 2-4-4-3-2-4, $periodText h',
    _ => 'no cover row is transcribed for $periodText h',
  };

  String get _columnTableName => '\u2068جدول 2-28\u2069';

  /// The beam width bands of جدول 2-26, no interpolation between them: a 150 mm
  /// beam sits in the 120 row, whose 2 h cell is a dash.
  double get beamBandMm =>
      beamWidthMm < 180 ? 120 : (beamContinuous ? 180 : 250);

  /// No cover reaches two hours at the 120 mm band.
  bool get beamTwoHourImpossible => beamBandMm < 180;

  /// جدول 2-25: the thickness a slab needs for this period.
  double get slabMinimumThicknessMm => switch (fireHours) {
    null => 0,
    1 || 1.5 || 2 => 100,
    3 || 4 => 150,
    _ => 0,
  };

  /// Prestressed members use their own rows, which are not transcribed.
  bool get fireVerdictAvailable => !prestressed;

  CoverField get slab => fields[0];
  CoverField get beam => fields[1];
  CoverField get column => fields[2];
  CoverField get footing => fields[3];

  /// The least dimension the column table allows at this aggregate and period.
  double get columnMinimumLeastDimensionMm =>
      aggregate == AggregateType.siliceous ? 300 : 250;

  /// The beam width the table allows, by continuity.
  double get beamMinimumWidthMm => beamContinuous ? 180 : 250;

  bool get beamWidthOk => beamWidthMm >= beamMinimumWidthMm;
  bool get columnDimensionOk =>
      columnLeastDimensionMm >= columnMinimumLeastDimensionMm;

  /// What the thickness table says about the slab, in three states rather
  /// than two.
  ///
  /// `slabMinimumThicknessMm` is zero where the print carries no row for the
  /// period - not where the slab is thin. Reading that zero as "the slab is
  /// below its minimum" is a judgement on a number nobody computed: the rule of
  /// this file is that a condition on a value that was not computed is a
  /// MISSING CHECK, not a refusal.
  SlabThicknessState get slabThicknessState {
    final min = slabMinimumThicknessMm;
    if (min <= 0) return SlabThicknessState.notComputed;
    return slabThicknessMm >= min
        ? SlabThicknessState.within
        : SlabThicknessState.below;
  }

  /// True only when the table gives a minimum and the slab meets it. Kept for
  /// the callers that ask a yes/no question, but a caller that paints a verdict
  /// reads [slabThicknessState]: a false here can mean "not computed".
  bool get slabThicknessOk => slabThicknessState == SlabThicknessState.within;

  /// The citation, clause and table name together, for the lines that carry
  /// both.
  String _cite(CoverField f) =>
      f.tableName.isEmpty ? f.table : '${f.table}, ${f.tableName}';

  /// One line per element: his value, the requirement, and which route closes
  /// it, if any.
  String verdictLine(CoverField f) {
    if (prestressed) {
      return '${f.label}: prestressed member. The reinforced rows do not apply: '
          'its fire rows are the lower block of \u2068جدول 2-25\u2069 and \u2068جدول 2-7\u2069, '
          'neither of which is transcribed, so no fire verdict is claimed';
    }
    if (fireHours == null) {
      return '${f.label} ${f.mm.toStringAsFixed(0)} mm: the project sets no fire '
          'period, so no fire requirement applies and no fire verdict is claimed';
    }
    if (!f.fireValueTranscribed && f.key != 'footing') {
      return '${f.label} ${f.mm.toStringAsFixed(0)} mm: no fire row is transcribed at '
          '$periodText h, so no fire verdict is claimed (${f.table})';
    }
    if (!f.fireApplies) {
      return '${f.label} ${f.mm.toStringAsFixed(0)} mm: no fire requirement applies, '
          'and no fire verdict is claimed';
    }
    final req = f.fireMinimumMm.toStringAsFixed(0);
    final got = f.mm.toStringAsFixed(0);
    if (f.meetsOnPlainCover) {
      return '${f.label} $got mm meets the $req mm required at 2 h on plain cover (${_cite(f)})';
    }
    if (f.meetsWithPlaster) {
      return '${f.label} $got mm is below the $req mm required at 2 h, and closes only through plaster: '
          '${f.plasterMm.toStringAsFixed(0)} mm of ${f.plasterType.label} adds '
          '${f.plasterEquivalentMm.toStringAsFixed(1)} mm, so ${f.effectiveCoverMm.toStringAsFixed(1)} mm '
          'equivalent against $req mm (${_cite(f)})';
    }
    return '${f.label} $got mm is below the $req mm required at 2 h, and plaster does not close it: '
        '${f.effectiveCoverMm.toStringAsFixed(1)} mm equivalent against $req mm (${_cite(f)})';
  }

  CoverInputs withValue(String key, double mm) => _copy(key: key, mm: mm);

  CoverInputs withPlaster(String key, double mm, PlasterType type) =>
      _copy(key: key, plasterMm: mm, plasterType: type);

  CoverInputs _copy({
    String? key,
    double? mm,
    double? plasterMm,
    PlasterType? plasterType,
  }) => CoverInputs(
    slabMm: key == 'slab' && mm != null ? mm : slabMm,
    beamMm: key == 'beam' && mm != null ? mm : beamMm,
    columnMm: key == 'column' && mm != null ? mm : columnMm,
    footingMm: key == 'footing' && mm != null ? mm : footingMm,
    slabPlasterMm: key == 'slab' && plasterMm != null
        ? plasterMm
        : slabPlasterMm,
    beamPlasterMm: key == 'beam' && plasterMm != null
        ? plasterMm
        : beamPlasterMm,
    columnPlasterMm: key == 'column' && plasterMm != null
        ? plasterMm
        : columnPlasterMm,
    footingPlasterMm: key == 'footing' && plasterMm != null
        ? plasterMm
        : footingPlasterMm,
    slabPlasterType: key == 'slab' && plasterType != null
        ? plasterType
        : slabPlasterType,
    beamPlasterType: key == 'beam' && plasterType != null
        ? plasterType
        : beamPlasterType,
    columnPlasterType: key == 'column' && plasterType != null
        ? plasterType
        : columnPlasterType,
    footingPlasterType: key == 'footing' && plasterType != null
        ? plasterType
        : footingPlasterType,
    aggregate: aggregate,
    aggregateSizeMm: aggregateSizeMm,
    beamContinuous: beamContinuous,
    beamWidthMm: beamWidthMm,
    columnLeastDimensionMm: columnLeastDimensionMm,
    slabThicknessMm: slabThicknessMm,
    exposure: exposure,
    durabilityCoverMm: durabilityCoverMm,
    fireHours: fireHours,
    prestressed: prestressed,
    fireProtectivePaint: fireProtectivePaint,
  );

  CoverInputs withGeometry({
    AggregateType? aggregate,
    double? aggregateSizeMm,
    bool? beamContinuous,
    double? beamWidthMm,
    double? columnLeastDimensionMm,
    double? slabThicknessMm,
  }) => CoverInputs(
    slabMm: slabMm,
    beamMm: beamMm,
    columnMm: columnMm,
    footingMm: footingMm,
    slabPlasterMm: slabPlasterMm,
    beamPlasterMm: beamPlasterMm,
    columnPlasterMm: columnPlasterMm,
    footingPlasterMm: footingPlasterMm,
    slabPlasterType: slabPlasterType,
    beamPlasterType: beamPlasterType,
    columnPlasterType: columnPlasterType,
    footingPlasterType: footingPlasterType,
    aggregate: aggregate ?? this.aggregate,
    aggregateSizeMm: aggregateSizeMm ?? this.aggregateSizeMm,
    beamContinuous: beamContinuous ?? this.beamContinuous,
    beamWidthMm: beamWidthMm ?? this.beamWidthMm,
    columnLeastDimensionMm:
        columnLeastDimensionMm ?? this.columnLeastDimensionMm,
    slabThicknessMm: slabThicknessMm ?? this.slabThicknessMm,
    exposure: exposure,
    durabilityCoverMm: durabilityCoverMm,
    fireHours: fireHours,
    prestressed: prestressed,
    fireProtectivePaint: fireProtectivePaint,
  );

  /// The same inputs at another period, or at no period at all.
  CoverInputs withFireHours(double? hours) => CoverInputs(
    slabMm: slabMm,
    beamMm: beamMm,
    columnMm: columnMm,
    footingMm: footingMm,
    slabPlasterMm: slabPlasterMm,
    beamPlasterMm: beamPlasterMm,
    columnPlasterMm: columnPlasterMm,
    footingPlasterMm: footingPlasterMm,
    slabPlasterType: slabPlasterType,
    beamPlasterType: beamPlasterType,
    columnPlasterType: columnPlasterType,
    footingPlasterType: footingPlasterType,
    aggregate: aggregate,
    beamContinuous: beamContinuous,
    beamWidthMm: beamWidthMm,
    columnLeastDimensionMm: columnLeastDimensionMm,
    slabThicknessMm: slabThicknessMm,
    exposure: exposure,
    durabilityCoverMm: durabilityCoverMm,
    fireHours: hours,
    prestressed: prestressed,
    fireProtectivePaint: fireProtectivePaint,
  );

  CoverInputs withDurability(ExposureClass cls, double mm) => CoverInputs(
    slabMm: slabMm,
    beamMm: beamMm,
    columnMm: columnMm,
    footingMm: footingMm,
    slabPlasterMm: slabPlasterMm,
    beamPlasterMm: beamPlasterMm,
    columnPlasterMm: columnPlasterMm,
    footingPlasterMm: footingPlasterMm,
    slabPlasterType: slabPlasterType,
    beamPlasterType: beamPlasterType,
    columnPlasterType: columnPlasterType,
    footingPlasterType: footingPlasterType,
    aggregate: aggregate,
    beamContinuous: beamContinuous,
    beamWidthMm: beamWidthMm,
    columnLeastDimensionMm: columnLeastDimensionMm,
    slabThicknessMm: slabThicknessMm,
    exposure: cls,
    durabilityCoverMm: mm,
    fireHours: fireHours,
    prestressed: prestressed,
    fireProtectivePaint: fireProtectivePaint,
  );

  /// One table reference in an English sentence: the Arabic word in its own
  /// right-to-left run, the number in its own left-to-right one.
  ///
  /// Both together in one run is what scrambled the sentence: the word and the
  /// digits share a run, the hyphen in '2-21' is a neutral between two numbers
  /// and the bidi algorithm lays it out as '21-2', and the reader gets
  /// '21-2 دجـة' - a clause reference that reads as noise, in a note whose
  /// whole point is that 25 mm is short of 40 mm at 2 hours.
  static String _tableRef(String number) =>
      '\u2066جدول\u2069 \u2066$number\u2069';

  /// The durability line for one element: the class, the range the table
  /// prints, the value the user read off it, and which of the two requirements
  /// governs.
  String durabilityLine(CoverField f) {
    if (!f.durabilitySet) {
      return '${f.label} durability: not set. ${_tableRef('2-21')} to '
          '${_tableRef('2-23')} print '
          '${exposure.label} ${exposure.printedRange}. Until the value is read off the table '
          'no durability verdict is claimed';
    }
    final fire = f.fireApplies ? f.fireMinimumMm : 0.0;
    final governing = f.durabilityGoverns ? 'durability' : 'fire';
    return '${f.label} durability ${f.durabilityMinimumMm.toStringAsFixed(0)} mm '
        '(${exposure.label}, ${_tableRef('2-21')} to ${_tableRef('2-23')}: '
        '${exposure.printedRange}) '
        'against fire ${fire.toStringAsFixed(0)} mm, so $governing governs at '
        '${f.governingCoverMm.toStringAsFixed(0)} mm';
  }

  /// The measurement point, from the code's own sentence rather than the table,
  /// which does not name it.
  String get coverMeasurementPoint =>
      'Cover is measured to the outside of the links: the code says '
      '\u2068الغطاء الخرساني خارج الكانات\u2069.';

  /// Note (أ) on p 2-41, carried as a requirement rather than accepted silently.
  String? meshRuleLine(CoverField f) => f.meshRuleTriggered
      ? '${f.label}: cover ${f.mm.toStringAsFixed(0)} mm is more than 40 mm outside the links, so '
            'note (أ) applies: the cover may separate, and precautions are required, such as a plaster '
            'layer with a reduced cover or an added mesh 20 mm from the face'
      : null;

  /// Fire-protective paint is note 3's route, allowed only subject to tests.
  String get paintNote => fireProtectivePaint
      ? 'Fire-protective paint is recorded as applied. Note 3 allows it only subject to tests and '
            'prints no tabulated figure, so it is not counted as a reduction of the cover here'
      : '';

  /// The element families whose own cover, with or without plaster, still falls
  /// short of their own table.
  int get failingElements => fields.where((f) => f.belowFireMinimum).length;
}
