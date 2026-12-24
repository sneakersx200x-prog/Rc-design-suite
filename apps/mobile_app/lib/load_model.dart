// The one load model of the project.
//
// Every screen that needs a load takes it from here: the beam design's areal
// figure, the frame's per-line dead and live, and the slabs. Before this the
// Beams screen carried a typed factored number while the frame built its own
// from its own fields, and the two disagreed about the load on the same slab.
//
// The numbers are his, from the Loads sheet of build357: slab self weight C27,
// SDL floor C25 (flooring, soffit plaster, partitions, extra), live C30, and
// the factors of Tables C9.
//
// Pure Dart: no Flutter, no file.

class LoadModel {
  const LoadModel({
    this.slabThicknessM = 0.14,
    this.concreteKnm3 = 25,
    this.sdlKnm2 = 3.395,
    this.liveKnm2 = 2.000,
    this.deadFactor = 1.400,
    this.liveFactor = 1.600,
    // His Loads C43 is 11.024 kN/m. Until the wall's own weight is confirmed,
    // the app holds that same line load as a weight and a height, so nothing
    // that was designed before this input existed moves: 3.72432 x 2.96 =
    // 11.024 kN/m. 5.30 (25 cm brick and plaster) and 12.50 are presets on the
    // screen, and one of them is what he picks when the wall is confirmed.
    this.wallKnm2 = 11.024 / 2.96,
    this.wallHeightM = 2.96,
  });

  /// The slab's thickness, which is the input the self weight is computed
  /// from. It used to be a stored 3.500 kN/m2: change the thickness on the
  /// plan and the load did not move, which is the one thing a load model must
  /// not do.
  final double slabThicknessM;

  /// kN/m3, his Inputs C30.
  final double concreteKnm3;

  /// His Loads C27, computed: 140 mm of concrete at 25 gives 3.500.
  double get slabSelfKnm2 => slabThicknessM * concreteKnm3;

  /// His Loads C25: flooring 1.995 + soffit plaster 0.400 + partitions and
  /// extra 1.000.
  final double sdlKnm2;

  /// His Loads C30.
  final double liveKnm2;

  /// His Tables C9.
  final double deadFactor;
  final double liveFactor;

  /// The wall on the exterior beam lines: what a square metre of it weighs,
  /// and the clear height it stands in.
  ///
  /// One input, and one product. His Loads C43 prints a line load in kN/m, and
  /// the app used to carry that number in three places - here, in the model as
  /// a constant, and on the frame screen - so the same wall weighed 11.024 in
  /// the beams, 11.024 in the frame and 37 in the load chain. A wall is not
  /// three numbers: it is a weight per square metre and a height, and every
  /// module reads the product.
  final double wallKnm2;
  final double wallHeightM;

  /// The wall line load on an exterior beam line, kN/m: the product of the two
  /// above. This is his C43, computed instead of typed.
  double get wallKnm => wallKnm2 * wallHeightM;

  double get totalDeadKnm2 => slabSelfKnm2 + sdlKnm2;

  /// His Loads C32: the factored areal design load, kN/m². 1.4 x 6.895 +
  /// 1.6 x 2.000 = 12.853, the number his sheet prints.
  double get factoredKnm2 => deadFactor * totalDeadKnm2 + liveFactor * liveKnm2;

  /// The service areal load, kN/m2: the same dead and live parts without the
  /// factors. 6.895 + 2.000 = 8.895 against his 12.853 factored.
  ///
  /// This is not the factored load divided by a guessed factor. The parts are
  /// the model's own - slab self weight, the superimposed dead, and the live -
  /// and the factors of his Tables C9 are what separate them, so the service set
  /// and the ultimate set are the same load cases at the same values.
  double get serviceKnm2 => totalDeadKnm2 + liveKnm2;

  LoadModel copyWith({
    double? slabThicknessM,
    double? sdlKnm2,
    double? liveKnm2,
    double? deadFactor,
    double? liveFactor,
    double? wallKnm2,
    double? wallHeightM,
  }) => LoadModel(
    slabThicknessM: slabThicknessM ?? this.slabThicknessM,
    sdlKnm2: sdlKnm2 ?? this.sdlKnm2,
    liveKnm2: liveKnm2 ?? this.liveKnm2,
    deadFactor: deadFactor ?? this.deadFactor,
    liveFactor: liveFactor ?? this.liveFactor,
    wallKnm2: wallKnm2 ?? this.wallKnm2,
    wallHeightM: wallHeightM ?? this.wallHeightM,
  );
}
