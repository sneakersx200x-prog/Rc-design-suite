// The slab's own weight, by the slab this building has.
//
// A solid slab weighs its thickness: t x density, which is the one line this
// figure used to be. A hollow-block floor (الهوردي) is a topping over ribs with
// blocks between them, so a square metre of it is the concrete in the topping
// plus the concrete in its share of the ribs plus its share of the blocks. That
// is lighter than the same total depth poured solid, and it is lighter by an
// amount that depends on the block, so the two cannot share one formula.
//
// The block's density is NOT in his workbook: Inputs!D1877 is the slab type the
// cover table reads, E1877 the aggregate, C1877 the fire period, and none of
// them is a block. So it is an input, and a hollow-block floor whose block
// density is not entered has no self weight rather than an invented one: a
// figure nobody gave is inherited by every beam, column and footing in the
// building, which is the defect this round is about.
//
// Pure Dart: no Flutter, no file.

/// The two floors this app can weigh. The name is about the construction, not
/// the cover table's slab type (slab_engine's `slabType`, Inputs!D1877), which
/// is a different question about the same word.
enum SlabKind {
  solid('Solid'),
  hollowBlock('Hollow block');

  const SlabKind(this.label);

  /// The word the screen shows.
  final String label;
}

/// What the self weight is computed from. The geometry is the ribbed panel's
/// own: e the clear space between ribs, b the rib width, so one rib carries a
/// strip S = e + b, and the blocks fill the rest of the depth under the topping.
class SlabSelfInputs {
  const SlabSelfInputs({
    required this.kind,
    required this.thicknessM,
    required this.concreteKnm3,
    this.toppingMm,
    this.ribWidthMm,
    this.ribSpacingMm,
    this.depthMm,
    this.blockKnm3,
  });

  final SlabKind kind;

  /// The solid slab's thickness, the model's one number. On a hollow-block
  /// floor the overall depth is [depthMm] and this is not read.
  final double thicknessM;

  /// kN/m3, his Inputs C30, from the Loads screen.
  final double concreteKnm3;

  /// The topping over the blocks, mm.
  final double? toppingMm;

  /// The rib's width, mm.
  final double? ribWidthMm;

  /// The clear space between two ribs, mm: e, not the centres S.
  final double? ribSpacingMm;

  /// The floor's overall depth, mm.
  final double? depthMm;

  /// The block's own density, kN/m3. His input; his workbook has no cell for it.
  final double? blockKnm3;
}

/// The answer, with the arithmetic that produced it and what is missing when it
/// could not be produced.
class SlabSelfWeight {
  const SlabSelfWeight({
    required this.knm2,
    this.missing = const [],
    this.working = '',
  });

  /// kN/m2, or null when an input the slab needs is not entered.
  final double? knm2;

  /// The inputs the figure is missing, in the screen's own words.
  final List<String> missing;

  /// The arithmetic, so a reader can check it: the numbers, not only the total.
  final String working;

  bool get known => knm2 != null;
}

/// The self weight of one square metre of this floor.
SlabSelfWeight slabSelfWeight(SlabSelfInputs i) {
  final g = i.concreteKnm3;
  if (i.kind == SlabKind.solid) {
    final t = i.thicknessM;
    if (!(t > 0) || !(g > 0)) {
      return const SlabSelfWeight(
        knm2: null,
        missing: ['the slab thickness'],
        working: '',
      );
    }
    return SlabSelfWeight(
      knm2: t * g,
      working:
          '${(t * 1000).toStringAsFixed(0)} mm x ${_n(g)} kN/m3 = '
          '${_n(t * g)} kN/m2',
    );
  }

  final missing = <String>[
    if (i.toppingMm == null) 'the topping thickness',
    if (i.ribWidthMm == null) 'the rib width',
    if (i.ribSpacingMm == null) 'the rib spacing',
    if (i.depthMm == null) 'the overall depth',
    if (i.blockKnm3 == null) 'the block density',
  ];
  if (missing.isNotEmpty) return SlabSelfWeight(knm2: null, missing: missing);

  final top = i.toppingMm! / 1000;
  final b = i.ribWidthMm!;
  final e = i.ribSpacingMm!;
  final s = e + b;
  final d = i.depthMm! / 1000;
  final below = d - top;
  if (!(top > 0) || !(below > 0) || !(b > 0) || !(e > 0) || !(g > 0)) {
    return const SlabSelfWeight(
      knm2: null,
      missing: ['a topping thinner than the overall depth'],
      working: '',
    );
  }
  if (!(i.blockKnm3! > 0)) {
    return const SlabSelfWeight(
      knm2: null,
      missing: ['a block density above zero'],
      working: '',
    );
  }

  // Per metre of floor, across the ribs: the topping is one full metre, the
  // ribs are b/S of it, and the blocks fill the e/S left over - all of them the
  // depth below the topping.
  final ribShare = b / s;
  final blockShare = e / s;
  final topping = top * g;
  final ribs = ribShare * below * g;
  final blocks = blockShare * below * i.blockKnm3!;
  final total = topping + ribs + blocks;
  return SlabSelfWeight(
    knm2: total,
    working:
        'topping ${(top * 1000).toStringAsFixed(0)} mm x ${_n(g)} = '
        '${_n(topping)}; ribs ${_n(ribShare)} x '
        '${(below * 1000).toStringAsFixed(0)} mm x ${_n(g)} = ${_n(ribs)}; '
        'blocks ${_n(blockShare)} x '
        '${(below * 1000).toStringAsFixed(0)} mm x ${_n(i.blockKnm3!)} = '
        '${_n(blocks)}; total ${_n(total)} kN/m2',
  );
}

String _n(double v) => v.toStringAsFixed(3);
