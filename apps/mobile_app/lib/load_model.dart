// The one load model of the project, derived from the loads he entered.
//
// Every screen that needs a load takes it from here: the beam design's areal
// figure, the frame's per-line dead and live, the slabs, the columns and the
// footings.
//
// This class used to carry its own copy of the numbers - 3.395 dead, 2.000
// live, 1.4 and 1.6, 25 kN/m3 - beside a Loads screen that carried the same
// facts under different keys, and the two could disagree. There are no numbers
// here any more: [LoadModel.of] builds it from [LoadsInputs], and a value he has
// not entered is null, so a design that needs it refuses instead of inheriting
// a figure nobody gave.
//
// Pure Dart: no Flutter, no file.

import 'loads_engine.dart';
import 'slab_self_weight.dart';

class LoadModel {
  const LoadModel({
    required this.slabThicknessM,
    required this.concreteKnm3,
    this.slabKind = SlabKind.solid,
    this.toppingMm,
    this.ribWidthMm,
    this.ribSpacingMm,
    this.depthMm,
    this.blockKnm3,
    required this.sdlKnm2,
    required this.liveKnm2,
    required this.deadFactor,
    required this.liveFactor,
    required this.wallKnm2,
    required this.wallHeightM,
  });

  /// The project's loads: the seven inputs of the Loads screen, the slab's
  /// thickness from the model, and the code's two factors.
  ///
  /// [sdlKnm2] is the four dead inputs added, so it is null until all four are
  /// entered: a sum with an unknown in it is not a sum. [liveKnm2] is his live
  /// load, null until he enters it.
  factory LoadModel.of(
    LoadsInputs i, {
    required double slabThicknessM,
    required double wallKnm2,
    required double wallHeightM,
    SlabKind slabKind = SlabKind.solid,
    double? toppingMm,
    double? ribWidthMm,
    double? ribSpacingMm,
    double? depthMm,
    double? blockKnm3,
  }) {
    final f = i.finishes;
    final p = i.plaster;
    final pa = i.partitions;
    final e = i.extra;
    final sdl = (f == null || p == null || pa == null || e == null)
        ? null
        : f + p + pa + e;
    return LoadModel(
      slabThicknessM: slabThicknessM,
      concreteKnm3: i.gConc,
      slabKind: slabKind,
      toppingMm: toppingMm,
      ribWidthMm: ribWidthMm,
      ribSpacingMm: ribSpacingMm,
      depthMm: depthMm,
      blockKnm3: blockKnm3,
      sdlKnm2: sdl,
      liveKnm2: i.live,
      deadFactor: kGammaDead,
      liveFactor: kGammaLive,
      wallKnm2: wallKnm2,
      wallHeightM: wallHeightM,
    );
  }

  /// His workbook's numbers, for a model that is built with nothing given.
  ///
  /// They live in one place - the reference inputs the Loads screen is checked
  /// against - so a model built for a test or a demo reads the same numbers the
  /// sheet does instead of a second copy of them inside this class.
  factory LoadModel.reference({double slabThicknessM = 0.14}) => LoadModel.of(
    referenceLoadsInputs(),
    slabThicknessM: slabThicknessM,
    // His Loads C43 is 11.024 kN/m over a 2.96 m clear height. Until the
    // wall's own weight is confirmed the app holds that line load as a weight
    // and a height, so nothing designed before this input existed moves.
    wallKnm2: 11.024 / 2.96,
    wallHeightM: 2.96,
  );

  /// The slab's thickness, which is the input the self weight is computed
  /// from. It is the model's one number, read here rather than typed again.
  final double slabThicknessM;

  /// kN/m3, his Inputs C30, from the Loads screen.
  final double concreteKnm3;

  /// Which floor this building has. A solid slab weighs its thickness; a
  /// hollow-block floor weighs its topping, its ribs and its blocks.
  final SlabKind slabKind;

  /// The hollow-block floor's geometry, from the ribbed panel's own inputs, and
  /// the block's density, which is his to enter. Not read on a solid slab.
  final double? toppingMm;
  final double? ribWidthMm;
  final double? ribSpacingMm;
  final double? depthMm;
  final double? blockKnm3;

  /// What the self weight is computed from, in one place.
  SlabSelfInputs get slabSelfInputs => SlabSelfInputs(
    kind: slabKind,
    thicknessM: slabThicknessM,
    concreteKnm3: concreteKnm3,
    toppingMm: toppingMm,
    ribWidthMm: ribWidthMm,
    ribSpacingMm: ribSpacingMm,
    depthMm: depthMm,
    blockKnm3: blockKnm3,
  );

  /// The slab's own weight: thickness x density on a solid slab, the topping
  /// plus the ribs plus the blocks on a hollow-block one. Null while an input
  /// it needs is missing, so a floor that has not been described is not weighed
  /// with a figure nobody gave.
  double? get slabSelfKnm2 => slabSelfWeight(slabSelfInputs).knm2;

  /// The inputs the self weight is missing, and the arithmetic it is made of.
  List<String> get slabSelfMissing => slabSelfWeight(slabSelfInputs).missing;
  String get slabSelfWorking => slabSelfWeight(slabSelfInputs).working;

  /// His Loads C25: flooring, soffit plaster, partitions and extra, added.
  /// Null until all four are entered.
  final double? sdlKnm2;

  /// His Loads C30, the live load. Null until he enters it.
  final double? liveKnm2;

  /// The code's factors, his Tables C9 and C10.
  final double deadFactor;
  final double liveFactor;

  /// The wall on the exterior beam lines: what a square metre of it weighs, and
  /// the clear height it stands in. One input and one product, so the beams,
  /// the frame and the load chain cannot weigh the same wall three ways.
  final double wallKnm2;
  final double wallHeightM;

  /// The wall line load on an exterior beam line, kN/m: his C43, computed.
  double get wallKnm => wallKnm2 * wallHeightM;

  /// The total dead load, kN/m2: the slab's own weight and the four inputs.
  double? get totalDeadKnm2 {
    final sdl = sdlKnm2;
    final self = slabSelfKnm2;
    return (sdl == null || self == null) ? null : self + sdl;
  }

  /// His Loads C32: the factored areal design load, kN/m2. 1.4 x 6.895 +
  /// 1.6 x 2.000 = 12.853, the number his sheet prints.
  ///
  /// Null while one of the two it needs is missing. A design load built on an
  /// unknown would be inherited by every element in the building, which is the
  /// defect this whole round is about.
  double? get factoredKnm2 {
    final dead = totalDeadKnm2;
    final live = liveKnm2;
    if (dead == null || live == null) return null;
    return deadFactor * dead + liveFactor * live;
  }

  /// The inputs this model is still missing, in the screen's own words.
  List<String> get missing => [
    ...slabSelfMissing,
    if (sdlKnm2 == null) 'the dead load (finishes, plaster, partitions, extra)',
    if (liveKnm2 == null) 'the live load',
  ];

  bool get complete => missing.isEmpty;

  LoadModel copyWith({
    double? slabThicknessM,
    SlabKind? slabKind,
    double? toppingMm,
    double? ribWidthMm,
    double? ribSpacingMm,
    double? depthMm,
    double? blockKnm3,
    double? concreteKnm3,
    double? sdlKnm2,
    double? liveKnm2,
    double? deadFactor,
    double? liveFactor,
    double? wallKnm2,
    double? wallHeightM,
  }) => LoadModel(
    slabThicknessM: slabThicknessM ?? this.slabThicknessM,
    slabKind: slabKind ?? this.slabKind,
    toppingMm: toppingMm ?? this.toppingMm,
    ribWidthMm: ribWidthMm ?? this.ribWidthMm,
    ribSpacingMm: ribSpacingMm ?? this.ribSpacingMm,
    depthMm: depthMm ?? this.depthMm,
    blockKnm3: blockKnm3 ?? this.blockKnm3,
    concreteKnm3: concreteKnm3 ?? this.concreteKnm3,
    sdlKnm2: sdlKnm2 ?? this.sdlKnm2,
    liveKnm2: liveKnm2 ?? this.liveKnm2,
    deadFactor: deadFactor ?? this.deadFactor,
    liveFactor: liveFactor ?? this.liveFactor,
    wallKnm2: wallKnm2 ?? this.wallKnm2,
    wallHeightM: wallHeightM ?? this.wallHeightM,
  );
}
