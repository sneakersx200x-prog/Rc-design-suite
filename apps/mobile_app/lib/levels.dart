// Levels, and the one datum every level in the app is measured from.
//
// His survey works from a benchmark he picks: he states the level of the mark,
// takes a backsight on it, and reads the staff at every point he wants a level
// for. The level of a point is the instrument height less the reading, and
// nothing else. This file is that arithmetic, and it is the only place in the
// app that turns a reading into a level.
//
// The building's own levels hang off the same datum. Storey heights say how far
// apart the floors are; they do not say where the building sits, and they never
// did. So the ground floor level comes from the survey, and every level above
// and below it - the soffits, the top of the building, the bottom of the
// footings - is the ground floor plus or minus what the model already holds.
// A screen that printed a level from anywhere else would be the second source
// this module exists to remove.
//
// Pure Dart: no Flutter, no file.

import 'building_model.dart';

/// What a surveyed point is for. The app asks for the two it cannot do without;
/// anything else he measures is listed with its level and used by nothing.
enum SurveyRole { naturalGround, groundFloor, other }

class SurveyPoint {
  const SurveyPoint({
    required this.label,
    this.readingM,
    this.role = SurveyRole.other,
  });

  final String label;

  /// The staff reading at the point, in metres, or null when he has not read
  /// it yet. A point nobody read is not a point at zero: the staff has no zero
  /// mark at the ground, so a missing reading is null and its level is null.
  final double? readingM;
  final SurveyRole role;
}

/// What he enters on the levels screen: the benchmark, the readings, and how
/// deep the footings found.
class LevelsInput {
  const LevelsInput({
    this.benchmarkLabel = 'BM1',
    this.benchmarkLevelM,
    this.backsightM,
    this.points = const [
      SurveyPoint(label: 'Natural ground', role: SurveyRole.naturalGround),
      SurveyPoint(label: 'Ground floor slab', role: SurveyRole.groundFloor),
    ],
    this.foundingDepthM,
    this.groundSlopeX,
    this.groundSlopeY,
  });

  /// The name the mark is called on site, and the level he has given it.
  ///
  /// The level is null until he sets it. The app used to open on 12.500 and
  /// compute the whole building off it, which is a datum nobody set: a mark's
  /// level is his decision, and a level off an opening value is an invention
  /// that looks like a survey.
  final String benchmarkLabel;
  final double? benchmarkLevelM;

  /// The backsight: the staff read on the benchmark itself. Null until he
  /// reads it - the instrument height is the mark plus this reading, and a
  /// height built on a reading nobody took is not a height.
  final double? backsightM;

  /// Every point he read from this instrument position.
  final List<SurveyPoint> points;

  /// How far below the ground floor the bottom of the footing is, in metres.
  /// The model holds the footing's thickness, not how deep it was founded, so
  /// this is the one number here that is his to set and the app cannot derive.
  final double? foundingDepthM;

  /// How the ground falls across the plan, in metres per metre, positive where
  /// it rises with x and with y. Null until he says the site is flat: a flat
  /// site is a fact about his site, and the app asserting it would put every
  /// level at the far corner out by the fall he never told it about.
  final double? groundSlopeX;
  final double? groundSlopeY;
}

/// One line of the level schedule: a name, its level, and how the number was
/// arrived at, in the same words the screen prints.
class LevelEntry {
  const LevelEntry({
    required this.name,
    required this.levelM,
    required this.source,
  });

  final String name;

  /// Null when the level cannot be computed yet: a survey with no ground floor
  /// reading has no ground floor, and a made-up zero is worse than a gap.
  final double? levelM;
  final String source;

  bool get known => levelM != null;
}

/// A level as a surveyor writes it: signed, three decimals, millimetre.
String levelText(double? v, {int places = 3}) {
  if (v == null) return '\u2014';
  final sign = v < 0 ? '-' : '+';
  return '$sign${v.abs().toStringAsFixed(places)}';
}

/// A reading, printed the way it was read: unsigned, three decimals. A reading
/// that was not taken prints as a dash, never as 0.000.
String readingText(double? v) => v == null ? '\u2014' : v.toStringAsFixed(3);

/// A level as a section or a sheet prints it: the number, signed, with the
/// bench mark it is measured from.
///
/// A drawing that carries only dimensions leaves the site to work out where the
/// member sits, and a drawing that carries a level with no mark leaves it to
/// guess what the level is against. So the mark goes on the line with the
/// number: "TOP OF FOOTING +11.834 m (BM1 +12.500 m)". A level the survey has
/// not given prints as missing, never as zero and never as a depth.
/// The datum line every drawing carries: what the mark is, and that every level
/// on the drawing is measured from it. One string, so two drawings on one card
/// cannot word it two ways.
String datumLineText(Levels? levels) {
  final markLabel = levels?.input.benchmarkLabel ?? 'BM';
  final markLevel = levels?.input.benchmarkLevelM;
  if (markLevel == null) return 'LEVEL NOT SET: no survey datum in the project';
  return '$markLabel = ${levelText(markLevel)} m \u00b7 ALL LEVELS FROM $markLabel';
}

String sectionLevelText(String what, double? levelM, Levels? levels) {
  final mark = levels?.input.benchmarkLabel ?? 'BM';
  final markLevel = levels?.input.benchmarkLevelM;
  if (levelM == null) {
    return '$what LEVEL NOT SET: no survey datum in the project';
  }
  final against = markLevel == null ? '' : ' ($mark ${levelText(markLevel)} m)';
  return '$what ${levelText(levelM)} m$against';
}

class Levels {
  const Levels({
    required this.input,
    required this.floors,
    required this.heightsM,
    required this.slabThicknessM,
    required this.footingThicknessM,
  });

  final LevelsInput input;
  final int floors;
  final List<double> heightsM;
  final double slabThicknessM;
  final double? footingThicknessM;

  /// The height of the instrument line: the benchmark plus the backsight.
  /// Null when the mark's level has not been entered - the whole schedule hangs
  /// off it, and a level off an opening default is a level nobody set.
  double? get instrumentHeightM {
    final bm = input.benchmarkLevelM;
    final bs = input.backsightM;
    if (bm == null || bs == null || bs <= 0) return null;
    return bm + bs;
  }

  /// The level of a point read from this instrument position.
  ///
  /// A reading of zero is not a reading: a staff has no zero mark at the
  /// ground, and a level that equals the instrument height is what a missing
  /// number produces. So a non-positive reading gives null, and the level that
  /// hangs off it is null too instead of being set equal to the instrument.
  double? levelOfReading(double? readingM) {
    final hi = instrumentHeightM;
    if (hi == null || readingM == null || readingM <= 0) return null;
    return hi - readingM;
  }

  /// The level of a surveyed point, or null when the reading is missing.
  double? levelOf(SurveyPoint p) => levelOfReading(p.readingM);

  SurveyPoint? _pointFor(SurveyRole role) {
    for (final p in input.points) {
      if (p.role == role) return p;
    }
    return null;
  }

  /// The natural ground level, from the point he marked as ground.
  double? get naturalGroundM {
    final p = _pointFor(SurveyRole.naturalGround);
    return p == null ? null : levelOfReading(p.readingM);
  }

  /// The ground floor level: the datum the building is set out from.
  double? get groundFloorM {
    final p = _pointFor(SurveyRole.groundFloor);
    return p == null ? null : levelOfReading(p.readingM);
  }

  /// The natural ground at a point in plan, from the one reading and the fall
  /// of the site.
  double? naturalGroundAt(double xM, double yM) {
    final ngl = naturalGroundM;
    final sx = input.groundSlopeX;
    final sy = input.groundSlopeY;
    // The one reading is at one point. Away from it the ground is that level
    // plus the fall, so without the fall the ground there is unknown.
    if (ngl == null || sx == null || sy == null) return null;
    return ngl + sx * xM + sy * yM;
  }

  /// The bottom of the footing under a column at (x, y): the founding depth is
  /// below the ground there, not below one corner of the site.
  double? bottomOfFootingAt(double xM, double yM) {
    final ground = naturalGroundAt(xM, yM);
    final depth = input.foundingDepthM;
    if (ground == null || depth == null) return null;
    return ground - depth;
  }

  /// The length of a column at (x, y): from the top of its footing all the way
  /// up to the roof, which is the concrete that actually exists in it.
  ///
  /// It used to stop at the ground floor, which made every column 1.2 m tall
  /// and its weight a fraction of what it is: the column above the ground
  /// floor was in no length at all. It is longer where the ground falls away,
  /// and the column's own weight follows this number.
  double? columnLengthAt(double xM, double yM) {
    final roof = roofLevelM;
    final bottom = bottomOfFootingAt(xM, yM);
    if (roof == null || bottom == null) return null;
    final t = footingThicknessM;
    return t == null ? null : roof - (bottom + t);
  }

  /// The stub of column between the top of the footing and the ground floor:
  /// the part a section through the ground shows.
  double? pedestalHeightAt(double xM, double yM) {
    final ffl = groundFloorM;
    final bottom = bottomOfFootingAt(xM, yM);
    if (ffl == null || bottom == null) return null;
    final t = footingThicknessM;
    return t == null ? null : ffl - (bottom + t);
  }

  /// The bottom of the footing, from the ground floor down by the founding
  /// depth.
  double? get bottomOfFootingM {
    final ffl = groundFloorM;
    final depth = input.foundingDepthM;
    return ffl == null || depth == null ? null : ffl - depth;
  }

  /// The top of the footing: its bottom plus the thickness the footings design
  /// gave it. One thickness, the deepest of the footings the project holds.
  double? get topOfFootingM {
    final bottom = bottomOfFootingM;
    final t = footingThicknessM;
    return bottom == null || t == null ? null : bottom + t;
  }

  /// The top of a footing of this thickness: its bottom plus the thickness.
  /// Each footing has its own, because they are not all the same depth.
  double? topOfFootingFor(double thicknessM) {
    final bottom = bottomOfFootingM;
    return bottom == null ? null : bottom + thicknessM;
  }

  /// How far the excavation goes below the natural ground: the dig depth.
  double? get excavationDepthM {
    final ngl = naturalGroundM;
    final bottom = bottomOfFootingM;
    return ngl == null || bottom == null ? null : ngl - bottom;
  }

  /// The level of the top of storey [storey], 1-based, counted from the ground
  /// floor. Storey 0 is the ground floor itself.
  double? storeyLevelM(int storey) {
    final ffl = groundFloorM;
    if (ffl == null) return null;
    if (storey <= 0) return ffl;
    final h = heightsM;
    final n = storey > h.length ? h.length : storey;
    var z = 0.0;
    for (var i = 0; i < n; i++) {
      z += h[i];
    }
    return ffl + z;
  }

  /// The underside of the slab poured at the top of storey [storey].
  double? soffitOfM(int storey) {
    final top = storeyLevelM(storey);
    return top == null ? null : top - slabThicknessM;
  }

  /// The soffit of a beam on [storey].
  ///
  /// The convention, stated once here because it is the kind of thing that is
  /// right on one drawing and wrong on the next: a beam's top is flush with the
  /// slab's top unless the project says otherwise. So the beam's soffit is the
  /// storey level less the beam's own depth, and the slab's soffit is the same
  /// level less the slab's thickness - two different numbers on one floor,
  /// which is what a floor looks like in section. Handing a beam the slab's
  /// soffit drops it by (depth - thickness) and floats it above the floor.
  double? beamSoffitOfM(int storey, {required double beamDepthM}) {
    final top = storeyLevelM(storey);
    if (top == null || beamDepthM <= 0) return null;
    return top - beamDepthM;
  }

  /// The top of the highest storey.
  double? get roofLevelM => storeyLevelM(floors);

  /// Every level the app prints, in the order a reader wants them: the survey
  /// first, because every other number comes from it, then the building from
  /// the dig upwards.
  List<LevelEntry> schedule() {
    final out = <LevelEntry>[
      LevelEntry(
        name: 'Benchmark ${input.benchmarkLabel}',
        levelM: input.benchmarkLevelM,
        source: input.benchmarkLevelM == null
            ? 'not entered: no level has been set on the mark'
            : 'the level he set on the mark',
      ),
      LevelEntry(
        name: 'Instrument height',
        levelM: instrumentHeightM,
        source: instrumentHeightM != null
            ? '${input.benchmarkLabel} + backsight '
                  '${readingText(input.backsightM)}'
            : input.benchmarkLevelM == null
            ? 'no benchmark level, so the instrument has no height'
            : 'no backsight on the mark, so the instrument has no height',
      ),
    ];
    for (final p in input.points) {
      final level = levelOfReading(p.readingM);
      out.add(
        LevelEntry(
          name: p.label,
          levelM: level,
          // A point with no reading says so where the level would be, instead
          // of printing a level that is really the instrument height.
          source: p.readingM == null
              ? 'no reading entered for this point'
              : p.readingM! <= 0
              ? 'a reading of zero is no reading'
              : level == null
              ? 'no instrument height, so the reading gives no level'
              : 'instrument height \u2212 reading ${readingText(p.readingM)}',
        ),
      );
    }
    out.addAll([
      LevelEntry(
        name: 'Bottom of footing',
        levelM: bottomOfFootingM,
        source: bottomOfFootingM != null
            ? 'ground floor \u2212 founding depth '
                  '${readingText(input.foundingDepthM)}'
            : groundFloorM == null
            ? 'no ground floor level, so there is nothing to dig below'
            : 'no founding depth entered, so there is no bottom to dig to',
      ),
      LevelEntry(
        name: 'Top of footing',
        levelM: topOfFootingM,
        source: bottomOfFootingM == null
            ? 'no bottom of footing yet'
            : 'bottom of footing + ${readingText(footingThicknessM)}',
      ),
    ]);
    for (var s = 1; s <= floors; s++) {
      out.add(
        LevelEntry(
          name: 'Storey $s top',
          levelM: storeyLevelM(s),
          source: groundFloorM == null
              ? 'no ground floor reading, so the storeys have no datum'
              : 'ground floor + the storey heights below it',
        ),
      );
      out.add(
        LevelEntry(
          name: 'Storey $s soffit',
          levelM: soffitOfM(s),
          source: storeyLevelM(s) == null
              ? 'no storey level to take the slab from'
              : 'storey $s top \u2212 slab ${readingText(slabThicknessM)}',
        ),
      );
    }
    return out;
  }

  /// The checks a level schedule has to pass before anyone sets out from it.
  /// Each one names what it compared, so a failure is actionable.
  List<LevelCheck> get checks {
    final out = <LevelCheck>[];
    final ngl = naturalGroundM;
    final ffl = groundFloorM;
    final bottom = bottomOfFootingM;

    out.add(
      LevelCheck(
        name: 'Ground floor above natural ground',
        ok: ngl == null || ffl == null ? null : ffl >= ngl,
        detail: ngl == null || ffl == null
            ? 'one of the two readings is missing'
            : 'ground floor ${levelText(ffl)} against ground '
                  '${levelText(ngl)}: ${readingText(ffl - ngl)} m of fill',
      ),
    );
    out.add(
      LevelCheck(
        name: 'Footing founded below ground',
        ok: ngl == null || bottom == null ? null : bottom < ngl,
        detail: ngl == null || bottom == null
            ? 'one of the two levels is missing'
            : 'bottom of footing ${levelText(bottom)} is '
                  '${readingText(ngl - bottom)} m below the ground',
      ),
    );
    out.add(
      LevelCheck(
        name: 'Top of footing below the ground floor',
        // A missing top of footing is not a pass: the old form compared
        // (topOfFootingM ?? 0) and every project without a footing thickness
        // came out below the ground floor, so the check printed PASS on a
        // number nobody had. No thickness is a check that cannot be made.
        ok: ffl == null || topOfFootingM == null ? null : topOfFootingM! < ffl,
        detail: ffl == null
            ? 'no ground floor level'
            : topOfFootingM == null
            ? 'no top of footing: the footings design has given no thickness'
            : 'top of footing ${levelText(topOfFootingM)} against the ground '
                  'floor ${levelText(ffl)}',
      ),
    );
    // The one closure a levels schedule has: the differences between the
    // levels must add up to the difference between the ends. It was printed
    // with a fixed "true" before, which is a check that cannot fail - the
    // numbers were shown side by side and nobody compared them. Now the roof
    // less the ground floor is compared to the sum of the storey heights, and
    // a survey that does not close says so.
    final roof = roofLevelM;
    final sum = heightsM.fold(0.0, (a, b) => a + b);
    final closes = ffl == null || roof == null
        ? null
        : ((roof - ffl) - sum).abs() <= 1e-9;
    out.add(
      LevelCheck(
        name: 'Storey heights add up to the roof',
        ok: closes,
        detail: ffl == null || roof == null
            ? 'no ground floor level'
            // The working is one equation, and on an Arabic screen the runs
            // of digits and signs around it reorder: it printed as
            // "15.500 = 13.334 + 28.834". Each run is isolated left to right
            // so the line reads roof, minus, floor, equals, difference.
            : '\u2066${levelText(roof)} \u2212 ${levelText(ffl)} = '
                  '${readingText(roof - ffl)} m\u2069 against the sum of the '
                  'heights, \u2066${readingText(sum)} m\u2069'
                  '${closes == true ? '' : ': the two do not agree'}',
      ),
    );
    return out;
  }

  /// The level of a storey the model holds, on this survey's datum. This is
  /// the single call the drawings use: the model's heights, the survey's
  /// datum, nothing else.
  double? absoluteLevelOfStorey(int storey) => storeyLevelM(storey);

  /// The model's own heights, kept here so a caller does not have to pass them
  /// twice and get the two copies out of step.
  static Levels of(
    BuildingModel model, {
    LevelsInput input = const LevelsInput(),
    double? footingThicknessM,
  }) => Levels(
    input: input,
    floors: model.floors,
    heightsM: model.heightsM,
    slabThicknessM: model.slabThicknessM,
    footingThicknessM: footingThicknessM,
  );
}

/// One line of the level check: what was compared, whether it holds, and the
/// comparison itself in words. [ok] is null when the check cannot be made yet,
/// which is neither a pass nor a failure.
class LevelCheck {
  const LevelCheck({
    required this.name,
    required this.ok,
    required this.detail,
  });

  final String name;
  final bool? ok;
  final String detail;

  String get state => switch (ok) {
    true => 'PASS',
    false => 'FAIL',
    null => 'REVIEW',
  };
}
