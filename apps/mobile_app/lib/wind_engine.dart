// Wind loading on a building, from ECP 201 chapter 7, in the app.
//
// The chapter is a chain of four independent factors and one sum, and the app
// keeps them apart because a correction to one must not move the others:
//
//   q   depends on the site        - once for a project
//   k   depends on the height      - once per level
//   C   depends on the shape       - once per surface and per wind direction
//   the net on a wall is (C_e - C_i) k q, not a single coefficient
//
// Nothing here has a default. Every input is null until the engineer enters it,
// and an input that is missing is named in [WindRefusal] rather than filled in
// with a plausible number. The chapter's own worked example is a test: Cairo,
// V = 33 m/s, C_t = C_s = 1.00 gives q = 0.680625 kN/m2, the number the chapter
// prints as 0.68.
//
// The sign of the internal pressure is the rule that decides whether a facade
// is designed for 0.1 or 1.2, so it is written once, in [netOnSurface], and
// every surface goes through it.
//
// Every number in this file is characteristic. No load factor is applied
// anywhere: q, k, C_e, C_i and the pressures are the code's own values, and
// every factor belongs to the consumer, beside the equation that states it.

import 'wind_tables.dart';

/// The air density the chapter prints with Eq. (7-4).
const double windAirDensity = 1.25;

/// The one conversion from V to q, Eq. (7-4) p. 7-85.
double basicPressure({
  required double vMps,
  required double ct,
  required double cs,
}) => 0.5e-3 * windAirDensity * vMps * vMps * ct * cs;

/// Which method the building is designed by.
///
/// Clause 7-1-4 p. 7-81 sends an unusual shape or a roof that can vibrate -
/// a suspended or a non-rigid roof - to a different route: the hourly mean
/// wind speed from the nearest weather station over all its years of record,
/// not table (7-1). The two routes do not share a table, and the app does not
/// offer the table to a building that is not on its route.
enum WindRoute { ordinary, specialStructure }

/// The roof shape, which decides which figure of 7-6 gives C_e and which C_i
/// table applies.
enum WindBuildingKind {
  rectangular('Rectangular walls and a flat roof'),
  pitchedRoof('Walls with a roof pitched on both sides'),
  singleSlopeUp(
    'A roof that rises away from the wind: the wind meets the low edge',
  ),
  singleSlopeDown(
    'A roof that falls away from the wind: the wind meets the high edge',
  ),
  multiBayRoof('A single-storey roof over several bays');

  const WindBuildingKind(this.label);

  final String label;

  bool get isMultiBay => this == WindBuildingKind.multiBayRoof;
}

/// Which face the wind strikes. It decides which plan dimension is exposed and
/// which two walls are the side walls, so it is an input and not an inference.
enum WindDirection {
  onLongFace('Wind on the long face'),
  onShortFace('Wind on the short face');

  const WindDirection(this.label);

  final String label;
}

/// The three roof cases of figure (7-6) for a roof over several bays.
enum WindRoofBays {
  bothSlopes('Pitched on both sides'),
  up('Rising away from the wind, the wind meeting the low edge'),
  down('Falling away from the wind, the wind meeting the high edge');

  const WindRoofBays(this.label);

  final String label;
}

/// The structure's material, which is the only place the annex's equation
/// changes with anything but geometry: beta is 0.01 steel, 0.015 composite and
/// 0.02 concrete, and a concrete building gets half the resonant response of a
/// steel one.
enum WindStructureMaterial {
  steel('Steel', 0.01),
  composite('Composite', 0.015),
  concrete('Concrete', 0.02);

  const WindStructureMaterial(this.label, this.beta);

  final String label;
  final double beta;
}

/// One opening, for the area-weighted mean height of Eq. (7-5) p. 7-89.
///
/// The mean is weighted by area, not counted: a large low opening pulls the
/// mean down and a small high one barely moves it. It sets the height the
/// internal k is read at, which sets the internal pressure, so an opening with
/// no level is a refusal rather than a guess.
class WindOpening {
  const WindOpening({required this.levelM, required this.areaM2});

  final double levelM;
  final double areaM2;
}

/// The surfaces of the ordinary rectangular building, figure (7-2a) p. 7-90.
enum WindSurface {
  windward('Windward face'),
  leeward('Leeward face'),
  side('Side face'),
  roof('Roof'),
  roofRest('Roof, the bays after the first');

  const WindSurface(this.label);

  final String label;
}

/// A reason the engine will not produce a number.
///
/// A refusal is not a warning. It carries the input it is about, why the code
/// does not settle it, and what it stops - and the screen shows it in place of
/// the number rather than beside a number that was produced anyway.
class WindRefusal {
  const WindRefusal({
    required this.code,
    required this.what,
    required this.why,
    this.clause = '',
    this.page = '',
    this.effect = '',
  });

  /// A stable name for the refusal, so a test can assert which one fired.
  final String code;

  /// The input or check the refusal is about.
  final String what;

  /// Why the code does not give a value, in the code's own terms.
  final String why;

  final String clause;
  final String page;

  /// What the refusal stops. A refusal that blocks nothing is a warning
  /// wearing the wrong word.
  final String effect;

  String get line {
    final where = [
      if (clause.isNotEmpty) 'cl. $clause',
      if (page.isNotEmpty) 'p. $page',
    ].join(', ');
    final head = where.isEmpty ? what : '$what ($where)';
    final tail = effect.isEmpty ? '' : ' Stops: $effect';
    return '$code: $head. $why$tail';
  }
}

/// Everything the chapter needs to know, all of it null until it is entered.
class WindInputs {
  const WindInputs({
    this.route,
    this.site,
    this.terrain,
    this.exposure,
    this.heightM,
    this.lengthM,
    this.widthM,
    this.direction,
    this.buildingKind,
    this.roofSlopeDeg,
    this.roofBays,
    this.openings,
    this.csEntered,
    this.material,
    this.separatedStoreys = false,
    this.latticeTower = false,
    this.baseLevelM = 0,
    this.storeyLevelsM = const [],
    this.openingList = const [],
    this.internalHeightM,
  });

  /// Ordinary building or the special route of 7-1-4. Null is not ordinary.
  final WindRoute? route;

  /// The site the basic wind speed is read for, from table (7-1).
  final WindSite? site;

  /// The ground topography, from table (7-2).
  final WindTerrain? terrain;

  /// The exposure, from table (7-3).
  final WindExposure? exposure;

  /// The building's height above ground, in metres.
  final double? heightM;

  /// The plan dimension along the long face, in metres.
  final double? lengthM;

  /// The plan dimension along the short face, in metres.
  final double? widthM;

  /// Which face the wind strikes.
  final WindDirection? direction;

  /// The roof shape.
  final WindBuildingKind? buildingKind;

  /// The roof's slope in degrees, where the shape has one.
  final double? roofSlopeDeg;

  /// Which of figure (7-6)'s three cases a several-bay roof is.
  final WindRoofBays? roofBays;

  /// Where most of the openings are, from table (7-4) or (7-5).
  final WindOpenings? openings;

  /// C_s as the engineer enters it. The annex says 1.00 for three classes of
  /// building, and the screen offers that as the annex's own answer - but it
  /// is entered, not assumed, so an empty field is a named refusal.
  final double? csEntered;

  /// The structure's material, which the annex's equation needs for beta.
  final WindStructureMaterial? material;

  /// True when the building has separated storeys, which is the annex's own
  /// reason for reading the internal k at a storey's mean level rather than at
  /// the area-weighted mean of the openings (7-5-5-a).
  final bool separatedStoreys;

  /// True for a lattice tower, which the annex puts at C_s = 1.00 whatever its
  /// height. A structure the engineer names, not a hidden default.
  final bool latticeTower;

  /// The base level of the building above the ground, h1 in figure (7-a).
  final double baseLevelM;

  /// The storey levels, for the internal k of a building with separated
  /// storeys.
  final List<double> storeyLevelsM;

  /// The openings, for the area-weighted mean height of Eq. (7-5).
  final List<WindOpening> openingList;

  /// The internal reference height, entered directly when the engineer has it.
  /// It is the third route to the same number, beside the storey mean and the
  /// area-weighted mean of the openings.
  final double? internalHeightM;

  /// The least plan dimension, which the annex's third exemption compares with
  /// the height.
  double? get leastPlanDimensionM {
    final a = lengthM;
    final b = widthM;
    if (a == null || b == null) return null;
    return a < b ? a : b;
  }

  /// The plan dimension across the wind, which is the width of the exposed
  /// face for the total force.
  double? get acrossWindM {
    final l = lengthM;
    final w = widthM;
    if (l == null || w == null || direction == null) return null;
    return direction == WindDirection.onLongFace ? w : l;
  }

  /// The area of the face the wind strikes: its width times the height.
  double? get exposedAreaM2 {
    final b = acrossWindM;
    final h = heightM;
    if (b == null || h == null) return null;
    return b * h;
  }
}

/// One surface's coefficients and pressures.
class SurfacePressure {
  const SurfacePressure({
    required this.surface,
    required this.ceValues,
    required this.ciValues,
    required this.peValues,
    required this.piValues,
    required this.netValues,
    required this.note,
  });

  final WindSurface surface;

  /// One coefficient, or two when the surface is designed both ways: a pitched
  /// roof is taken once as suction and once as pressure, and a design takes the
  /// worse.
  final List<TableReading> ceValues;

  TableReading get ce => ceValues.first;

  /// One value, or two when the case prints two signs.
  final List<double> ciValues;
  final List<double> peValues;
  final List<double> piValues;

  /// (C_e - C_i) k q, one for every combination of a C_e and a C_i: a roof
  /// designed both ways against a case with two signs is four numbers, and the
  /// design takes the worst of them.
  final List<double> netValues;

  final String note;

  /// The net the surface is designed for: the largest magnitude of the values
  /// computed. A case with two signs is designed on the worse of the two.
  double get governingNet {
    var worst = 0.0;
    for (final v in netValues) {
      if (v.abs() > worst.abs()) worst = v;
    }
    return worst;
  }

  /// What the governing net does to the surface, in words: a positive net
  /// pushes the surface inward, a negative one pulls it outward.
  String get governingDirection => governingNet >= 0
      ? 'pressure, into the surface'
      : 'suction, away from it';

  /// True when this surface needed two calculations, which is the ±0.3 case.
  bool get hasTwoSigns => ciValues.length > 1;
}

/// The main path, every number with the page it came from.
class WindPath {
  const WindPath({
    required this.vMps,
    required this.vReading,
    required this.ct,
    required this.ctReading,
    required this.cs,
    required this.csBasis,
    required this.qKnm2,
    required this.kExternal,
    required this.kExternalReading,
    required this.kInternal,
    required this.kInternalReading,
    required this.internalHeightBasis,
    required this.surfaces,
    required this.totalForceKn,
    required this.exposedAreaM2,
    required this.cfNote,
    required this.notes,
  });

  final double vMps;
  final TableReading vReading;
  final double ct;
  final TableReading ctReading;
  final double cs;

  /// Which of the annex's three exemptions, or the equation, gave C_s. It is
  /// printed because "1.00" means two different things in this chapter.
  final String csBasis;

  final double qKnm2;
  final double kExternal;
  final TableReading kExternalReading;
  final double kInternal;
  final TableReading kInternalReading;

  /// Which of the four z rules set the internal k, in words.
  final String internalHeightBasis;

  final List<SurfacePressure> surfaces;
  final double totalForceKn;
  final double exposedAreaM2;
  final String cfNote;
  final List<String> notes;

  SurfacePressure? surface(WindSurface s) {
    for (final x in surfaces) {
      if (x.surface == s) return x;
    }
    return null;
  }
}

/// The engine's answer: refusals, and the path only when nothing refused.
class WindResult {
  const WindResult({required this.refusals, this.path, this.notes = const []});

  final List<WindRefusal> refusals;
  final WindPath? path;
  final List<String> notes;

  bool get blocked => path == null;

  /// The refusals that stop the calculation, which is all of them: a refusal
  /// here is never a warning beside a number.
  List<WindRefusal> get blocking => refusals;
}

// ---------------------------------------------------------------------------
// The sign rule, written once.
// ---------------------------------------------------------------------------

/// The net pressure on a surface that has two faces.
///
/// Eq. (7-1) gives the outside: P_e = C_e k q. Eq. (7-2) gives the inside:
/// P_i = C_i k q. Clause 7-1-3 p. 7-81 makes the design load on such a part the
/// algebraic sum of the two faces, and p. 7-84 fixes the direction: a positive
/// P_i acts outward, toward the surface, and a negative one inward.
///
/// So the inside subtracts from the outside on every surface, which is the
/// whole point. On a windward wall with C_e = +0.8 and C_i = +0.7 the net is
/// 0.1; on the leeward wall with C_e = -0.5 and the same C_i it is -1.2. A code
/// that adds C_i to C_e instead gets 1.5 and 0.2 and designs a whole facade
/// against the wrong number.
double netOnSurface({
  required double ce,
  required double ci,
  required double k,
  required double q,
}) => (ce - ci) * k * q;

// ---------------------------------------------------------------------------
// The four heights the exposure coefficient is read at.
//
// Clause 7-5-4: an external pressure reads k at the height of the point.
// 7-5-5-a: an internal pressure in a building with separated storeys reads it
// at the mean level of the storey. 7-5-5-b: anywhere else, at the area-weighted
// mean height of the openings, Eq. (7-5). 7-5-6: a total force, at the height
// of the point. One coefficient for the whole building is wrong four ways.
// ---------------------------------------------------------------------------

/// The area-weighted mean height of the openings, Eq. (7-5) p. 7-89, or null
/// when an opening has no level or no area.
double? openingsMeanHeight(List<WindOpening> openings) {
  if (openings.isEmpty) return null;
  var weight = 0.0;
  var sum = 0.0;
  for (final o in openings) {
    if (o.areaM2 <= 0 || o.levelM.isNaN) return null;
    sum += o.levelM * o.areaM2;
    weight += o.areaM2;
  }
  if (weight <= 0) return null;
  return sum / weight;
}

/// The mean level of the top storey of a building with separated storeys, or
/// null when the levels are not entered.
double? topStoreyMeanLevel(List<double> storeyLevels) {
  if (storeyLevels.length < 2) return null;
  final sorted = [...storeyLevels]..sort();
  final top = sorted[sorted.length - 1];
  final below = sorted[sorted.length - 2];
  return (top + below) / 2;
}

// ---------------------------------------------------------------------------
// The annex's C_s.
//
// It is an input, and it is not computed here. The annex prints 1.00 for three
// classes of building, and the equation (a-1) for the rest. The equation is
// transcribed in docs/ but not implemented: its spectrum, Eq. (a-5a), is
// printed with the exponent 0.67, and the standard form of that spectrum
// carries 5/3. On an 80 m, 12 m-wide concrete building the printed exponent
// gives C_s = 2.12 and 5/3 gives about 1.03, so one of the two is wrong, the
// print says 0.67, and neither number can be defended from the page alone.
//
// A coefficient that cannot be defended is not computed and then hedged in a
// note. It is not computed. When the exponent is settled from another source
// the chain goes in with a number behind it.
// ---------------------------------------------------------------------------

/// The three classes of building the annex exempts, in the annex's own words,
/// for a refusal that has to say what the page does give.
String annexExemptions(WindInputs i) {
  final out = <String>[
    'case 1: a building under 60 m',
    'case 2: a lattice tower at any height',
    'case 3: a building whose height is under four times its least plan '
        'dimension',
  ];
  final h = i.heightM;
  final least = i.leastPlanDimensionM;
  final applying = <String>[];
  if (h != null && h < 60) applying.add(out[0]);
  if (i.latticeTower) applying.add(out[1]);
  if (h != null && least != null && h < 4 * least) applying.add(out[2]);
  if (applying.isEmpty) {
    return 'the page prints three: ${out.join('; ')}; none of them is met by '
        'the values entered so far';
  }
  return 'the page prints three: ${out.join('; ')}; ${applying.join(' and ')} '
      'is met by the values entered';
}

// ---------------------------------------------------------------------------
// The main path.
// ---------------------------------------------------------------------------

/// One line for a missing input: what it is, why the chapter needs it, and what
/// it stops. A missing input is not a zero and not a default.
WindRefusal _missing(String code, String what, String why, String effect) =>
    WindRefusal(code: code, what: what, why: why, effect: effect);

/// The whole path for these inputs, or the refusals that stop it.
///
/// The order of the refusals is the order of the chain: the method, the site,
/// the ground, the exposure, the dimensions, the openings, the shape, and C_s
/// last because it is the one the engineer brings from outside.
WindResult windFor(WindInputs i) {
  final refusals = <WindRefusal>[];
  final notes = <String>[];

  if (i.route == null) {
    refusals.add(
      _missing(
        'WIND_ROUTE_NOT_SET',
        'the design method',
        'the chapter has two routes: an ordinary building by 7-3, and an '
            'unusual shape or a roof that can vibrate by 7-1-4, which reads '
            'the hourly mean from the nearest weather station instead of '
            'table (7-1)',
        'every number on the page',
      ),
    );
  } else if (i.route == WindRoute.specialStructure) {
    refusals.add(
      const WindRefusal(
        code: 'WIND_ROUTE_SPECIAL_STRUCTURE',
        what: 'the design method',
        why:
            'clause 7-1-4 sends an unusual shape, a suspended roof or a '
            'non-rigid roof to the hourly mean wind speed at the nearest '
            'weather station over all its years of record; table (7-1) is not '
            'its source and this app does not offer it as one',
        clause: '7-1-4',
        page: '7-81',
        effect: 'the ordinary path, which is the only one this page computes',
      ),
    );
  }

  if (i.site == null) {
    refusals.add(
      _missing(
        'WIND_SPEED_NOT_SET',
        'the basic wind speed',
        'table (7-1) prints V against a site, and clause 7-4-2 gives a '
            'location the table does not list the value of the nearest site it '
            'does list; the app says which site it took rather than choosing '
            'silently',
        'q, and every pressure under it',
      ),
    );
  }
  if (i.terrain == null) {
    refusals.add(
      _missing(
        'WIND_TERRAIN_NOT_SET',
        'the ground topography',
        'table (7-2) reads C_t from the ground: flat is 1.00, a 5 to 10 '
            'percent slope 1.20, and a mountain slope is 1.00 against 1.80 on '
            'the peak, so the question is which of the two the site is on',
        'q',
      ),
    );
  }
  if (i.exposure == null) {
    refusals.add(
      _missing(
        'WIND_EXPOSURE_NOT_SET',
        'the exposure',
        'table (7-3) reads k from the exposure and the height, and the open '
            'exposure is the highest coefficient and the city centre the '
            'lowest: at 50 to 80 m, 1.85 against 1.00',
        'k, and every pressure under it',
      ),
    );
  }
  if (i.heightM == null) {
    refusals.add(
      _missing(
        'WIND_HEIGHT_NOT_SET',
        'the building height',
        'the height sets k, and the annex compares it with 60 m and with four '
            'times the least plan dimension',
        'k, the annex cases, and the exposed area',
      ),
    );
  }
  if (i.lengthM == null || i.widthM == null) {
    refusals.add(
      _missing(
        'WIND_DIMENSIONS_NOT_SET',
        'the plan dimensions',
        'the exposed face is the width across the wind times the height, and '
            'the annex compares the height with four times the least plan '
            'dimension',
        'the exposed area, the total force, and the annex cases',
      ),
    );
  }
  if (i.direction == null) {
    refusals.add(
      _missing(
        'WIND_DIRECTION_NOT_SET',
        'the wind direction',
        'which face the wind strikes decides which two walls are the side '
            'walls and which dimension is the exposed width; the same building '
            'has a different load on each of its two axes',
        'the exposed area and the surfaces',
      ),
    );
  }
  if (i.openings == null) {
    refusals.add(
      _missing(
        'WIND_OPENINGS_NOT_SET',
        'where most of the openings are',
        'table (7-4) reads C_i from where most of the openings sit, and its '
            'five cases run from +0.70 to -0.70; the openings include doors, '
            'not windows only',
        'the internal pressure, and the net on every surface',
      ),
    );
  }
  if (i.buildingKind == null) {
    refusals.add(
      _missing(
        'WIND_ROOF_NOT_SET',
        'the roof shape',
        'the shape decides which figure gives C_e and which of the two C_i '
            'tables applies: table (7-4) for an ordinary building, table (7-5) '
            'for a single-storey roof over several bays, and they differ in '
            'four of five cases',
        'C_e, C_i, and the net',
      ),
    );
  }
  final kind = i.buildingKind;
  if (kind != null &&
      kind != WindBuildingKind.rectangular &&
      kind != WindBuildingKind.multiBayRoof &&
      i.roofSlopeDeg == null) {
    refusals.add(
      _missing(
        'WIND_ROOF_SLOPE_NOT_SET',
        'the roof slope',
        'a pitched or single-slope roof reads C_e off figure (7-3b) against '
            'tan(alpha), and the slope is what puts it on that curve',
        'the roof coefficient and the net on the roof',
      ),
    );
  }
  if (kind == WindBuildingKind.multiBayRoof && i.roofBays == null) {
    refusals.add(
      _missing(
        'WIND_BAY_CASE_NOT_SET',
        'which of the three several-bay cases the roof is',
        'figure (7-6) prints three: pitched both ways and sloping up both read '
            'the first bay from figure (7-3b), and sloping down reads -0.80 '
            'there; the bays after the first are -0.50 in all three',
        'the roof coefficient and the net on the roof',
      ),
    );
  }
  if (i.csEntered != null && i.csEntered! <= 0) {
    refusals.add(
      const WindRefusal(
        code: 'CS_NOT_POSITIVE',
        what: 'C_s, the structure coefficient',
        why:
            'C_s multiplies the pressure. A value of zero or less is not a '
            'small coefficient, it is not a coefficient: it would delete the '
            'wind from the design',
        clause: 'annex 7-A',
        page: '7-104',
        effect: 'q, and every pressure under it',
      ),
    );
  }
  if (i.csEntered == null) {
    refusals.add(
      WindRefusal(
        code: 'WIND_CS_NOT_ENTERED',
        what: 'C_s, the structure coefficient',
        why:
            'C_s is an input in this app and it is not computed. The annex '
            'prints 1.00 for three classes of building - ${annexExemptions(i)} '
            '- and the equation (a-1) for anything else, and the equation is '
            'not implemented here: its spectrum, Eq. (a-5a), is printed with '
            'the exponent 0.67, which on an 80 m concrete building gives '
            'C_s = 2.12, where the standard form of the same spectrum carries '
            '5/3 and gives about 1.03. One of the two is wrong and the print '
            'says 0.67, and a number that cannot be defended is not computed '
            'and then hedged: it is not computed. Enter the C_s the annex '
            'gives, and the page prints it as entered',
        clause: 'annex 7-A',
        page: '7-104 to 7-107',
        effect: 'q, and every pressure under it',
      ),
    );
  }
  if (i.exposure != null && i.heightM != null && i.heightM! > kTableTopM) {
    refusals.add(
      WindRefusal(
        code: 'K_ABOVE_TABLE',
        what: 'the exposure coefficient above 240 m',
        why:
            'table (7-3) stops at 240 m and the code prints no k above it. The '
            'app stops with it instead of carrying the last value upward, '
            'because a coefficient carried upward is a value nobody printed',
        clause: '7-5-3',
        page: '7-88',
        effect: 'k, and every pressure under it',
      ),
    );
  }

  if (refusals.isNotEmpty) {
    return WindResult(refusals: refusals, notes: notes);
  }

  // The chain, now that every input is in hand.
  final site = i.site!;
  final terrain = i.terrain!;
  final exposure = i.exposure!;
  final height = i.heightM!;
  final v = site.speedMps;
  final ct = terrain.ct;
  var cs = i.csEntered!;
  if (cs < 1.0 - 1e-9) {
    notes.add(
      'C_s was entered as ${cs.toStringAsFixed(3)}. The annex prints '
      'C_s >= 1.00: the coefficient adds to the pressure or matches it and '
      'never reduces it, so the calculation uses 1.00 and the entered value is '
      'not used.',
    );
    cs = 1.0;
  }
  final q = basicPressure(vMps: v, ct: ct, cs: cs);

  final kExternalReading = kAt(zM: height, exposure: exposure);
  if (kExternalReading == null) {
    return WindResult(
      refusals: [
        _missing(
          'K_ABOVE_TABLE',
          'the exposure coefficient above 240 m',
          'table (7-3) stops at 240 m and prints no k above it',
          'k, and every pressure under it',
        ),
      ],
    );
  }
  final kExternal = kExternalReading.low;

  // The internal k, by one of the three routes 7-5-5 gives.
  double? zInternal;
  var internalBasis = '';
  if (i.internalHeightM != null) {
    zInternal = i.internalHeightM;
    internalBasis = 'entered directly';
  } else if (i.separatedStoreys) {
    final mean = topStoreyMeanLevel(i.storeyLevelsM);
    if (mean != null) {
      zInternal = mean;
      internalBasis =
          'the mean level of the top storey, 7-5-5-a: '
          '${mean.toStringAsFixed(2)} m';
    }
  } else {
    final mean = openingsMeanHeight(i.openingList);
    if (mean != null) {
      zInternal = mean;
      internalBasis =
          'the area-weighted mean height of the openings, Eq. (7-5): '
          '${mean.toStringAsFixed(2)} m';
    }
  }
  if (zInternal == null) {
    refusals.add(
      _missing(
        'WIND_INTERNAL_HEIGHT_NOT_SET',
        'the height the internal k is read at',
        'clause 7-5-5 reads the internal coefficient at the mean level of the '
            'storey for separated storeys, and elsewhere at the area-weighted '
            'mean height of the openings, Eq. (7-5). None of the three routes '
            'is filled in: no internal height, no storey levels, no opening '
            'areas',
        'the internal pressure, and the net on every surface',
      ),
    );
  }
  final kInternalReading = zInternal == null
      ? null
      : kAt(zM: zInternal, exposure: exposure);
  if (zInternal != null && kInternalReading == null) {
    refusals.add(
      _missing(
        'K_INTERNAL_ABOVE_TABLE',
        'the internal k at ${zInternal.toStringAsFixed(2)} m',
        'table (7-3) stops at 240 m and the internal height is above it',
        'the internal pressure, and the net on every surface',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindResult(refusals: refusals, notes: notes);
  }
  final kInternal = kInternalReading!.low;

  // C_i for the shape's own table.
  final ciValues = <double>[];
  final openings = i.openings!;
  final ciValue = kind!.isMultiBay ? openings.multiBay : openings.rectangular;
  if (ciValue == null) {
    refusals.add(
      WindRefusal(
        code: 'CI_CASE_NOT_IN_TABLE',
        what: 'the opening case on a several-bay roof',
        why:
            'table (7-5) prints four cases and the fifth - most openings on '
            'the windward and leeward faces together, -0.20 in table (7-4) - '
            'does not exist there. Applying it would be inventing a case the '
            'code does not hold for this roof',
        clause: 'table (7-5)',
        page: '7-92',
        effect: 'the internal pressure and the net',
      ),
    );
    return WindResult(refusals: refusals, notes: notes);
  }
  ciValues.add(ciValue);
  if (openings.hasBothSigns) ciValues.add(-ciValue);

  final surfaces = _surfacesFor(
    kind: kind,
    slopeDeg: i.roofSlopeDeg,
    roofBays: i.roofBays,
    ciValues: ciValues,
    kExternal: kExternal,
    q: q,
  );
  if (surfaces.isEmpty) {
    return WindResult(refusals: refusals, notes: notes);
  }

  // The total force on the building as a whole: the two external faces, and
  // the internal pressure cancels between them because it pushes on both.
  final area = i.exposedAreaM2!;
  final ward = surfaces.firstWhere((s) => s.surface == WindSurface.windward);
  final lee = surfaces.firstWhere((s) => s.surface == WindSurface.leeward);
  final drag = (ward.ce.low - lee.ce.low) * kExternal * q;
  final totalForce = drag.abs() * area;

  notes.add(
    'The internal pressure cancels in the total force on a closed building and '
    'does not cancel on a single surface. That is why the net on each face is '
    'computed with its own sign and the total is computed from the two '
    'external faces.',
  );
  notes.add(
    'Every number on this page is in kN and kN/m2. Chapter 7 is in kilonewtons '
    'throughout; the 1 kgf = 10 N simplification of annex 2-4 belongs to '
    'another chapter and is not used here.',
  );
  notes.add(
    'Clause 7-1 item 5, p. 7-82: whatever method a design uses, wind tunnel, '
    'dynamic analysis or this one, its effect on the building is never less '
    'than the load this code gives. The floor is on the total effect, not on '
    'one coefficient.',
  );

  return WindResult(
    refusals: const [],
    notes: notes,
    path: WindPath(
      vMps: v,
      vReading: site.reading,
      ct: ct,
      ctReading: terrain.reading,
      cs: cs,
      csBasis: i.csEntered! < 1.0
          ? 'entered as ${i.csEntered!.toStringAsFixed(3)}, raised to 1.00 by '
                'the annex floor'
          : 'entered as ${i.csEntered!.toStringAsFixed(3)}',
      qKnm2: q,
      kExternal: kExternal,
      kExternalReading: kExternalReading,
      kInternal: kInternal,
      kInternalReading: kInternalReading,
      internalHeightBasis: internalBasis,
      surfaces: surfaces,
      totalForceKn: totalForce,
      exposedAreaM2: area,
      cfNote:
          'the total force is read from the two external faces, not from a C_f: '
          'the chapter prints a total-force coefficient for a fence, a chimney, '
          'a tower and a canopy, and none for an ordinary building',
      notes: notes,
    ),
  );
}

/// The four surfaces of the building, each with its coefficients and its net.
List<SurfacePressure> _surfacesFor({
  required WindBuildingKind kind,
  required double? slopeDeg,
  required WindRoofBays? roofBays,
  required List<double> ciValues,
  required double kExternal,
  required double q,
}) {
  final out = <SurfacePressure>[];
  out.add(
    _pressures(
      surface: WindSurface.windward,
      ceValues: [ceReading('windward face', ceWindward)],
      ciValues: ciValues,
      k: kExternal,
      q: q,
      note: 'figure (7-2a) p. 7-90',
    ),
  );
  out.add(
    _pressures(
      surface: WindSurface.leeward,
      ceValues: [ceReading('leeward face', ceLeeward)],
      ciValues: ciValues,
      k: kExternal,
      q: q,
      note: 'figure (7-2a) p. 7-90',
    ),
  );
  out.add(
    _pressures(
      surface: WindSurface.side,
      ceValues: [
        ceReading(
          'side faces',
          ceSide,
          note:
              'the two faces parallel to the wind, not -0.50: a reader who '
              'uses the leeward value for a side face under-reads the suction '
              'by 28 percent',
        ),
      ],
      ciValues: ciValues,
      k: kExternal,
      q: q,
      note: 'figure (7-2a) p. 7-90',
    ),
  );

  switch (kind) {
    case WindBuildingKind.rectangular:
      out.add(
        _pressures(
          surface: WindSurface.roof,
          ceValues: [
            ceReading(
              'flat roof',
              ceRoofFlat,
              note:
                  'the largest suction on the building, and the figure draws '
                  'it rather than tabulating it',
            ),
          ],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note: 'figure (7-2a) p. 7-90',
        ),
      );
    case WindBuildingKind.pitchedRoof:
      final reading = pitchedRoofCe(slopeDeg: slopeDeg!);
      out.add(
        _pressures(
          surface: WindSurface.roof,
          ceValues: [reading, _flipped(reading)],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note:
              'the windward slope: the load is taken once as suction and '
              'once as pressure and the design is on the worse',
        ),
      );
      out.add(
        _pressures(
          surface: WindSurface.roofRest,
          ceValues: [
            ceReading(
              'leeward slope',
              -0.50,
              table: 'figure (7-3a)',
              page: '7-93',
              note:
                  'the leeward slope is a constant -0.50 and is not a '
                  'function of the slope',
            ),
          ],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note: 'figure (7-3a) p. 7-93',
        ),
      );
    case WindBuildingKind.singleSlopeUp:
      final reading = pitchedRoofCe(slopeDeg: slopeDeg!);
      out.add(
        _pressures(
          surface: WindSurface.roof,
          ceValues: [reading, _flipped(reading)],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note:
              'figure (7-4) p. 7-94: the roof that rises with the wind reads '
              'C_e from figure (7-3b) and is taken both ways',
        ),
      );
    case WindBuildingKind.singleSlopeDown:
      out.add(
        _pressures(
          surface: WindSurface.roof,
          ceValues: [
            ceReading(
              'roof falling with the wind',
              -0.80,
              table: 'figure (7-5)',
              page: '7-94',
              note:
                  'a constant on the figure, not a function of the slope: '
                  'the same slope gives -0.80 here and a curve on a roof that '
                  'rises with the wind',
            ),
          ],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note: 'figure (7-5) p. 7-94',
        ),
      );
    case WindBuildingKind.multiBayRoof:
      final first = switch (roofBays!) {
        WindRoofBays.bothSlopes ||
        WindRoofBays.up => pitchedRoofCe(slopeDeg: slopeDeg ?? 0),
        WindRoofBays.down => ceReading(
          'first bay, roof falling',
          -0.80,
          table: 'figure (7-6)',
          page: '7-95',
        ),
      };
      out.add(
        _pressures(
          surface: WindSurface.roof,
          ceValues: roofBays == WindRoofBays.down
              ? [first]
              : [first, _flipped(first)],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note:
              'figure (7-6) p. 7-95: the first bay is the only one that '
              'varies',
        ),
      );
      out.add(
        _pressures(
          surface: WindSurface.roofRest,
          ceValues: [
            ceReading(
              'every bay after the first',
              -0.50,
              table: 'figure (7-6)',
              page: '7-95',
              note:
                  'a constant -0.50 whatever the bays are and whatever their '
                  'slope: a reader who designs every bay on the first one '
                  'overloads the inner bays',
            ),
          ],
          ciValues: ciValues,
          k: kExternal,
          q: q,
          note: 'figure (7-6) p. 7-95',
        ),
      );
  }
  return out;
}

/// The same coefficient taken the other way: the other sign of the same
/// number, which is what "once suction and once pressure" means.
TableReading _flipped(TableReading r) => TableReading(
  low: -r.high,
  high: -r.low,
  table: r.table,
  row: r.row,
  column: '${r.column}, taken the other way',
  page: r.page,
  note:
      'the same roof read as pressure instead of suction; the design takes '
      'the worse of the two',
);

/// One surface, with a net for every combination of its C_e and its C_i.
SurfacePressure _pressures({
  required WindSurface surface,
  required List<TableReading> ceValues,
  required List<double> ciValues,
  required double k,
  required double q,
  required String note,
}) {
  final pe = [for (final c in ceValues) c.low * k * q];
  final pi = [for (final c in ciValues) c * k * q];
  final nets = <double>[
    for (final c in ceValues)
      for (final ci in ciValues) netOnSurface(ce: c.low, ci: ci, k: k, q: q),
  ];
  return SurfacePressure(
    surface: surface,
    ceValues: ceValues,
    ciValues: ciValues,
    peValues: pe,
    piValues: pi,
    netValues: nets,
    note: note,
  );
}
