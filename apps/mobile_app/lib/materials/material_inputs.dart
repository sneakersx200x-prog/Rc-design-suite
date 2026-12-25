// The material inputs a project carries, with his workbook's own values as the
// starting point.
//
// Every default here is a cell of `b501t1d4c_gk-fix.xlsx`, read on 2026-12-25,
// not a recommendation: the openings percentage, the two brick types, the waste
// and the whole mix block are the numbers his file already holds. A project
// that has never had them changed reads them, so a new project shows his
// numbers on the first frame without anything being written; the moment he
// edits one it is stored in the project under the `materials` module, and
// `restoreSheetValues` takes the project back to the sheet by removing what he
// stored - the same rule the rest of the app follows, where an emptied field is
// a field he withdrew and not a field of zero.

import 'package:engineering_core/engineering_core.dart';

import '../project_store.dart';

/// The inputs the material takeoff needs, in the sheet's own units.
class MaterialInputs {
  const MaterialInputs({
    required this.openingsPercent,
    required this.externalBrick,
    required this.internalBrick,
    required this.brickWastePercent,
    required this.externalThicknessMm,
    required this.internalThicknessMm,
    required this.wallHeightM,
    required this.internalWallLengthPerM2,
    required this.plasterThicknessMm,
    required this.floorMortarThicknessMm,
    required this.sandFillThicknessMm,
    required this.masonryMortar,
    required this.plasterMortar,
    required this.mix,
  });

  /// `المدخلات Inputs`!C83.
  final double openingsPercent;

  /// `المدخلات Inputs`!C81.
  final BrickType externalBrick;

  /// `المدخلات Inputs`!C85.
  final BrickType internalBrick;

  /// `جداول Tables`!C88.
  final double brickWastePercent;

  /// `المدخلات Inputs`!C80.
  final double externalThicknessMm;

  /// `المدخلات Inputs`!C86.
  final double internalThicknessMm;

  /// `المدخلات Inputs`!C82.
  final double wallHeightM;

  /// `المدخلات Inputs`!C87.
  final double internalWallLengthPerM2;

  /// `المدخلات Inputs`!C84.
  final double plasterThicknessMm;

  /// `المدخلات Inputs`!C71.
  final double floorMortarThicknessMm;

  /// `المدخلات Inputs`!C73.
  final double sandFillThicknessMm;

  /// `المدخلات Inputs`!C122.
  final MortarMix masonryMortar;

  /// `المدخلات Inputs`!C123.
  final MortarMix plasterMortar;

  /// The mix block, `المدخلات Inputs` C108:C121.
  final MixInputs mix;

  /// The project module these inputs are stored under.
  static const String module = 'materials';

  static const String openingsKey = 'openingsPercent';
  static const String externalBrickKey = 'externalBrick';
  static const String internalBrickKey = 'internalBrick';
  static const String brickWasteKey = 'brickWastePercent';
  static const String externalThicknessKey = 'externalThicknessMm';
  static const String internalThicknessKey = 'internalThicknessMm';
  static const String wallHeightKey = 'wallHeightM';
  static const String internalLengthKey = 'internalWallLengthPerM2';
  static const String plasterKey = 'plasterThicknessMm';
  static const String floorMortarKey = 'floorMortarThicknessMm';
  static const String sandFillKey = 'sandFillThicknessMm';
  static const String masonryMortarKey = 'masonryMortar';
  static const String plasterMortarKey = 'plasterMortar';
  static const String mixKey = 'mix';

  /// His file's values, cell for cell. The same object every time, so a screen
  /// comparing against "the sheet" compares against one thing.
  static const MaterialInputs fromSheet = MaterialInputs(
    openingsPercent: 20,
    externalBrick: BrickType.red25x12x6,
    internalBrick: BrickType.hollowRed25x12x12,
    brickWastePercent: 5,
    externalThicknessMm: 250,
    internalThicknessMm: 120,
    wallHeightM: 2.6,
    internalWallLengthPerM2: 0.3,
    plasterThicknessMm: 20,
    floorMortarThicknessMm: 30,
    sandFillThicknessMm: 60,
    masonryMortar: MortarMix.oneToFour,
    plasterMortar: MortarMix.oneToThree,
    mix: MixInputs.fromWorkbookB501t1d4c,
  );

  /// The inputs this project carries, falling back one key at a time to
  /// [fromSheet]. A project that has never stored anything reads the sheet
  /// whole; a project where he changed the openings reads his number and the
  /// sheet's for everything else.
  static MaterialInputs of(Project? project) {
    if (project == null) return fromSheet;
    final s = fromSheet;
    return MaterialInputs(
      openingsPercent: project.number(module, openingsKey, s.openingsPercent),
      externalBrick:
          BrickType.fromName(
            project.value<String>(module, externalBrickKey) ?? '',
          ) ??
          s.externalBrick,
      internalBrick:
          BrickType.fromName(
            project.value<String>(module, internalBrickKey) ?? '',
          ) ??
          s.internalBrick,
      brickWastePercent: project.number(
        module,
        brickWasteKey,
        s.brickWastePercent,
      ),
      externalThicknessMm: project.number(
        module,
        externalThicknessKey,
        s.externalThicknessMm,
      ),
      internalThicknessMm: project.number(
        module,
        internalThicknessKey,
        s.internalThicknessMm,
      ),
      wallHeightM: project.number(module, wallHeightKey, s.wallHeightM),
      internalWallLengthPerM2: project.number(
        module,
        internalLengthKey,
        s.internalWallLengthPerM2,
      ),
      plasterThicknessMm: project.number(
        module,
        plasterKey,
        s.plasterThicknessMm,
      ),
      floorMortarThicknessMm: project.number(
        module,
        floorMortarKey,
        s.floorMortarThicknessMm,
      ),
      sandFillThicknessMm: project.number(
        module,
        sandFillKey,
        s.sandFillThicknessMm,
      ),
      masonryMortar:
          MortarMix.fromLabel(
            project.value<String>(module, masonryMortarKey) ?? '',
          ) ??
          s.masonryMortar,
      plasterMortar:
          MortarMix.fromLabel(
            project.value<String>(module, plasterMortarKey) ?? '',
          ) ??
          s.plasterMortar,
      mix: _mixOf(project, s.mix),
    );
  }

  static MixInputs _mixOf(Project project, MixInputs fallback) {
    final stored = project.value<Map>(module, mixKey);
    if (stored == null) return fallback;
    double d(String k, double f) {
      final v = stored[k];
      return v is num ? v.toDouble() : f;
    }

    return MixInputs(
      fcuMpa: d('fcuMpa', fallback.fcuMpa),
      slump: SlumpClass.fromLabel('${stored['slump'] ?? ''}') ?? fallback.slump,
      maxAggregateMm: d('maxAggregateMm', fallback.maxAggregateMm),
      stdDeviationMpa: d('stdDeviationMpa', fallback.stdDeviationMpa),
      sandPercent: d('sandPercent', fallback.sandPercent),
      minCementKgM3: d('minCementKgM3', fallback.minCementKgM3),
      sgCement: d('sgCement', fallback.sgCement),
      sgSand: d('sgSand', fallback.sgSand),
      sgGravel: d('sgGravel', fallback.sgGravel),
      sandBulkKgM3: d('sandBulkKgM3', fallback.sandBulkKgM3),
      gravelBulkKgM3: d('gravelBulkKgM3', fallback.gravelBulkKgM3),
      airPercent: d('airPercent', fallback.airPercent),
      k: d('k', fallback.k),
      maxWaterCement: d('maxWaterCement', fallback.maxWaterCement),
      admixturePercent: d('admixturePercent', fallback.admixturePercent),
    );
  }

  /// Stores these inputs in the project.
  void saveTo(Project project) {
    project.setValue(module, openingsKey, openingsPercent);
    project.setValue(module, externalBrickKey, externalBrick.name);
    project.setValue(module, internalBrickKey, internalBrick.name);
    project.setValue(module, brickWasteKey, brickWastePercent);
    project.setValue(module, externalThicknessKey, externalThicknessMm);
    project.setValue(module, internalThicknessKey, internalThicknessMm);
    project.setValue(module, wallHeightKey, wallHeightM);
    project.setValue(module, internalLengthKey, internalWallLengthPerM2);
    project.setValue(module, plasterKey, plasterThicknessMm);
    project.setValue(module, floorMortarKey, floorMortarThicknessMm);
    project.setValue(module, sandFillKey, sandFillThicknessMm);
    project.setValue(module, masonryMortarKey, masonryMortar.label);
    project.setValue(module, plasterMortarKey, plasterMortar.label);
    project.setValue(module, mixKey, mixToMap(mix));
  }

  /// The mix block as the project file stores it. One place builds it, so the
  /// settings screen and a whole-project save cannot disagree about a key.
  static Map<String, dynamic> mixToMap(MixInputs mix) => <String, dynamic>{
    'fcuMpa': mix.fcuMpa,
    'slump': mix.slump.label,
    'maxAggregateMm': mix.maxAggregateMm,
    'stdDeviationMpa': mix.stdDeviationMpa,
    'sandPercent': mix.sandPercent,
    'minCementKgM3': mix.minCementKgM3,
    'sgCement': mix.sgCement,
    'sgSand': mix.sgSand,
    'sgGravel': mix.sgGravel,
    'sandBulkKgM3': mix.sandBulkKgM3,
    'gravelBulkKgM3': mix.gravelBulkKgM3,
    'airPercent': mix.airPercent,
    'k': mix.k,
    'maxWaterCement': mix.maxWaterCement,
    'admixturePercent': mix.admixturePercent,
  };

  /// Takes the project back to his file's values: every key this screen owns is
  /// removed, so [of] answers [fromSheet] again. The project is not otherwise
  /// touched.
  static void restoreSheetValues(Project project) {
    for (final key in <String>[
      openingsKey,
      externalBrickKey,
      internalBrickKey,
      brickWasteKey,
      externalThicknessKey,
      internalThicknessKey,
      wallHeightKey,
      internalLengthKey,
      plasterKey,
      floorMortarKey,
      sandFillKey,
      masonryMortarKey,
      plasterMortarKey,
      mixKey,
    ]) {
      project.clear(module, key);
    }
  }

  /// Whether this project still holds the sheet's values unchanged, which is
  /// what the settings row says under the restore button.
  bool get isSheetValues => this == fromSheet || _sameAs(fromSheet);

  bool _sameAs(MaterialInputs o) =>
      openingsPercent == o.openingsPercent &&
      externalBrick.name == o.externalBrick.name &&
      internalBrick.name == o.internalBrick.name &&
      brickWastePercent == o.brickWastePercent &&
      externalThicknessMm == o.externalThicknessMm &&
      internalThicknessMm == o.internalThicknessMm &&
      wallHeightM == o.wallHeightM &&
      internalWallLengthPerM2 == o.internalWallLengthPerM2 &&
      plasterThicknessMm == o.plasterThicknessMm &&
      floorMortarThicknessMm == o.floorMortarThicknessMm &&
      sandFillThicknessMm == o.sandFillThicknessMm &&
      masonryMortar.label == o.masonryMortar.label &&
      plasterMortar.label == o.plasterMortar.label &&
      mix.fcuMpa == o.mix.fcuMpa &&
      mix.slump == o.mix.slump &&
      mix.maxAggregateMm == o.mix.maxAggregateMm &&
      mix.stdDeviationMpa == o.mix.stdDeviationMpa &&
      mix.sandPercent == o.mix.sandPercent &&
      mix.minCementKgM3 == o.mix.minCementKgM3 &&
      mix.sgCement == o.mix.sgCement &&
      mix.sgSand == o.mix.sgSand &&
      mix.sgGravel == o.mix.sgGravel &&
      mix.sandBulkKgM3 == o.mix.sandBulkKgM3 &&
      mix.gravelBulkKgM3 == o.mix.gravelBulkKgM3 &&
      mix.airPercent == o.mix.airPercent &&
      mix.k == o.mix.k &&
      mix.maxWaterCement == o.mix.maxWaterCement &&
      mix.admixturePercent == o.mix.admixturePercent;

  MaterialInputs copyWith({
    double? openingsPercent,
    BrickType? externalBrick,
    BrickType? internalBrick,
    double? brickWastePercent,
    double? externalThicknessMm,
    double? internalThicknessMm,
    double? wallHeightM,
    double? internalWallLengthPerM2,
    double? plasterThicknessMm,
    double? floorMortarThicknessMm,
    double? sandFillThicknessMm,
    MortarMix? masonryMortar,
    MortarMix? plasterMortar,
    MixInputs? mix,
  }) => MaterialInputs(
    openingsPercent: openingsPercent ?? this.openingsPercent,
    externalBrick: externalBrick ?? this.externalBrick,
    internalBrick: internalBrick ?? this.internalBrick,
    brickWastePercent: brickWastePercent ?? this.brickWastePercent,
    externalThicknessMm: externalThicknessMm ?? this.externalThicknessMm,
    internalThicknessMm: internalThicknessMm ?? this.internalThicknessMm,
    wallHeightM: wallHeightM ?? this.wallHeightM,
    internalWallLengthPerM2:
        internalWallLengthPerM2 ?? this.internalWallLengthPerM2,
    plasterThicknessMm: plasterThicknessMm ?? this.plasterThicknessMm,
    floorMortarThicknessMm:
        floorMortarThicknessMm ?? this.floorMortarThicknessMm,
    sandFillThicknessMm: sandFillThicknessMm ?? this.sandFillThicknessMm,
    masonryMortar: masonryMortar ?? this.masonryMortar,
    plasterMortar: plasterMortar ?? this.plasterMortar,
    mix: mix ?? this.mix,
  );
}
