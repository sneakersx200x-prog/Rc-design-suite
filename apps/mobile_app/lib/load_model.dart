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
    this.slabSelfKnm2 = 3.500,
    this.sdlKnm2 = 3.395,
    this.liveKnm2 = 2.000,
    this.deadFactor = 1.400,
    this.liveFactor = 1.600,
    this.wallKnm = 11.024,
  });

  /// His Loads C27: 140 mm of concrete at 25.
  final double slabSelfKnm2;

  /// His Loads C25: flooring 1.995 + soffit plaster 0.400 + partitions and
  /// extra 1.000.
  final double sdlKnm2;

  /// His Loads C30.
  final double liveKnm2;

  /// His Tables C9.
  final double deadFactor;
  final double liveFactor;

  /// His Loads C43: the wall line load on an exterior beam line, kN/m.
  final double wallKnm;

  double get totalDeadKnm2 => slabSelfKnm2 + sdlKnm2;

  /// His Loads C32: the factored areal design load, kN/m². 1.4 x 6.895 +
  /// 1.6 x 2.000 = 12.853, the number his sheet prints.
  double get factoredKnm2 => deadFactor * totalDeadKnm2 + liveFactor * liveKnm2;

  LoadModel copyWith({
    double? slabSelfKnm2,
    double? sdlKnm2,
    double? liveKnm2,
    double? deadFactor,
    double? liveFactor,
    double? wallKnm,
  }) =>
      LoadModel(
        slabSelfKnm2: slabSelfKnm2 ?? this.slabSelfKnm2,
        sdlKnm2: sdlKnm2 ?? this.sdlKnm2,
        liveKnm2: liveKnm2 ?? this.liveKnm2,
        deadFactor: deadFactor ?? this.deadFactor,
        liveFactor: liveFactor ?? this.liveFactor,
        wallKnm: wallKnm ?? this.wallKnm,
      );
}
