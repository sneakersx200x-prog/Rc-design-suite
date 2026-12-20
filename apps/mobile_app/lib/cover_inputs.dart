// Concrete cover, one value per element family, the fire check each one
// carries, and the two routes the code allows to close a gap.
//
// His Inputs sheet carries the four covers and they are the defaults here:
// slab 20 mm (Inputs C32), beam 25 (C33), column 25 (C34), footing 50 (C35).
// He types them; the app never raises one to make a check pass.
//
// The fire period is two hours, which he set. At two hours, from the 2025 print:
//   slabs    cover 25 mm, thickness 100 mm   (جدول ٢-٥, p 2-39)
//   beams    cover 30 mm, width at least 180 continuous or 250 simply supported
//                                            (جدول ٢-٦, p 2-39)
//   columns  cover 40 mm, least dimension 250 with carbonate or medium-weight
//            aggregate, 300 with siliceous (جدول ٢-٨, p 2-41)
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
    this.plasterMm = 0,
    this.plasterType = PlasterType.none,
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
  final double absoluteMinimumMm;

  /// The workbook cell this default came from, printed on the card so the
  /// binding is visible rather than claimed.
  final String sourceCell;

  bool get fireApplies => fireMinimumMm > 0;

  /// The equivalent cover the plaster adds, per the note: 0.6 of its thickness
  /// for cement mortar, capped at 25 mm for lightweight insulating plaster.
  double get plasterEquivalentMm => switch (plasterType) {
        PlasterType.none => 0,
        PlasterType.cementMortar => 0.6 * plasterMm,
        PlasterType.lightweightInsulating => (0.6 * plasterMm).clamp(0, 25).toDouble(),
      };

  double get effectiveCoverMm => mm + plasterEquivalentMm;

  bool get meetsOnPlainCover => fireApplies && mm >= fireMinimumMm;
  bool get meetsWithPlaster => fireApplies && !meetsOnPlainCover && effectiveCoverMm >= fireMinimumMm;
  bool get belowFireMinimum => fireApplies && !meetsOnPlainCover && !meetsWithPlaster;
  bool get belowAbsoluteMinimum => mm < absoluteMinimumMm;
}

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
    this.beamContinuous = true,
    this.beamWidthMm = 250,
    this.columnLeastDimensionMm = 300,
    this.slabThicknessMm = 140,
  });

  final double slabMm, beamMm, columnMm, footingMm;
  final double slabPlasterMm, beamPlasterMm, columnPlasterMm, footingPlasterMm;
  final PlasterType slabPlasterType, beamPlasterType, columnPlasterType, footingPlasterType;

  /// Columns: the aggregate moves the minimum least dimension, not the cover.
  final AggregateType aggregate;

  /// Beams: continuity and width are part of the table's own conditions.
  final bool beamContinuous;
  final double beamWidthMm;

  final double columnLeastDimensionMm;
  final double slabThicknessMm;

  static const double firePeriodHours = 2;

  List<CoverField> get fields => [
        CoverField(
          key: 'slab',
          sourceCell: 'Inputs!C32',
          label: 'Slab cover',
          mm: slabMm,
          plasterMm: slabPlasterMm,
          plasterType: slabPlasterType,
          fireMinimumMm: 25,
          table: 'cl 2-4-4-3-2-1, 2 h, \u2068جدول ٢-٥\u2069',
          absoluteMinimumMm: 15,
        ),
        CoverField(
          key: 'beam',
          sourceCell: 'Inputs!C33',
          label: 'Beam cover',
          mm: beamMm,
          plasterMm: beamPlasterMm,
          plasterType: beamPlasterType,
          fireMinimumMm: 30,
          table: 'cl 2-4-4-3-2-2, 2 h, \u2068جدول ٢-٦\u2069',
          absoluteMinimumMm: 20,
        ),
        CoverField(
          key: 'column',
          sourceCell: 'Inputs!C34',
          label: 'Column cover',
          mm: columnMm,
          plasterMm: columnPlasterMm,
          plasterType: columnPlasterType,
          fireMinimumMm: 40,
          table: 'cl 2-4-4-3-2-4, 2 h, \u2068جدول ٢-٨\u2069',
          absoluteMinimumMm: 20,
        ),
        CoverField(
          key: 'footing',
          sourceCell: 'Inputs!C35',
          label: 'Footing cover',
          mm: footingMm,
          plasterMm: footingPlasterMm,
          plasterType: footingPlasterType,
          fireMinimumMm: 0,
          table: 'no fire table applies to a footing',
          absoluteMinimumMm: 40,
        ),
      ];

  CoverField get slab => fields[0];
  CoverField get beam => fields[1];
  CoverField get column => fields[2];
  CoverField get footing => fields[3];

  /// The least dimension the column table allows at this aggregate and period.
  double get columnMinimumLeastDimensionMm => aggregate == AggregateType.siliceous ? 300 : 250;

  /// The beam width the table allows, by continuity.
  double get beamMinimumWidthMm => beamContinuous ? 180 : 250;

  bool get beamWidthOk => beamWidthMm >= beamMinimumWidthMm;
  bool get columnDimensionOk => columnLeastDimensionMm >= columnMinimumLeastDimensionMm;
  bool get slabThicknessOk => slabThicknessMm >= 100;

  /// One line per element: his value, the requirement, and which route closes
  /// it, if any.
  String verdictLine(CoverField f) {
    if (!f.fireApplies) {
      return '${f.label} ${f.mm.toStringAsFixed(0)} mm: no fire requirement applies, '
          'and no fire verdict is claimed';
    }
    final req = f.fireMinimumMm.toStringAsFixed(0);
    final got = f.mm.toStringAsFixed(0);
    if (f.meetsOnPlainCover) {
      return '${f.label} $got mm meets the $req mm required at 2 h on plain cover (${f.table})';
    }
    if (f.meetsWithPlaster) {
      return '${f.label} $got mm is below the $req mm required at 2 h, and closes only through plaster: '
          '${f.plasterMm.toStringAsFixed(0)} mm of ${f.plasterType.label} adds '
          '${f.plasterEquivalentMm.toStringAsFixed(1)} mm, so ${f.effectiveCoverMm.toStringAsFixed(1)} mm '
          'equivalent against $req mm';
    }
    return '${f.label} $got mm is below the $req mm required at 2 h, and plaster does not close it: '
        '${f.effectiveCoverMm.toStringAsFixed(1)} mm equivalent against $req mm (${f.table})';
  }

  CoverInputs withValue(String key, double mm) => _copy(key: key, mm: mm);

  CoverInputs withPlaster(String key, double mm, PlasterType type) =>
      _copy(key: key, plasterMm: mm, plasterType: type);

  CoverInputs _copy({String? key, double? mm, double? plasterMm, PlasterType? plasterType}) =>
      CoverInputs(
        slabMm: key == 'slab' && mm != null ? mm : slabMm,
        beamMm: key == 'beam' && mm != null ? mm : beamMm,
        columnMm: key == 'column' && mm != null ? mm : columnMm,
        footingMm: key == 'footing' && mm != null ? mm : footingMm,
        slabPlasterMm: key == 'slab' && plasterMm != null ? plasterMm : slabPlasterMm,
        beamPlasterMm: key == 'beam' && plasterMm != null ? plasterMm : beamPlasterMm,
        columnPlasterMm: key == 'column' && plasterMm != null ? plasterMm : columnPlasterMm,
        footingPlasterMm: key == 'footing' && plasterMm != null ? plasterMm : footingPlasterMm,
        slabPlasterType: key == 'slab' && plasterType != null ? plasterType : slabPlasterType,
        beamPlasterType: key == 'beam' && plasterType != null ? plasterType : beamPlasterType,
        columnPlasterType: key == 'column' && plasterType != null ? plasterType : columnPlasterType,
        footingPlasterType:
            key == 'footing' && plasterType != null ? plasterType : footingPlasterType,
        aggregate: aggregate,
        beamContinuous: beamContinuous,
        beamWidthMm: beamWidthMm,
        columnLeastDimensionMm: columnLeastDimensionMm,
        slabThicknessMm: slabThicknessMm,
      );

  CoverInputs withGeometry({
    AggregateType? aggregate,
    bool? beamContinuous,
    double? beamWidthMm,
    double? columnLeastDimensionMm,
    double? slabThicknessMm,
  }) =>
      CoverInputs(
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
        beamContinuous: beamContinuous ?? this.beamContinuous,
        beamWidthMm: beamWidthMm ?? this.beamWidthMm,
        columnLeastDimensionMm: columnLeastDimensionMm ?? this.columnLeastDimensionMm,
        slabThicknessMm: slabThicknessMm ?? this.slabThicknessMm,
      );

  /// The element families whose own cover, with or without plaster, still falls
  /// short of their own table.
  int get failingElements => fields.where((f) => f.belowFireMinimum).length;
}
