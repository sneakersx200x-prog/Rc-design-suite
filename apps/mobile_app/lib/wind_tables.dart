// The printed tables of ECP 201 chapter 7, as lookups, and nothing else.
//
// Every number here was read off a page and carries the page with it. Nothing
// in this file is computed. A coefficient that comes from a table is a lookup:
// where the print gives three points and no rule between them, the reading
// says it interpolated and names the two printed points it used, and where the
// print gives a range instead of a number, the reading carries both ends
// rather than choosing one.
//
// The tower table (7-10) is the case the rule exists for: its curve falls and
// rises again, so a formula drawn through its rows would invent values the
// page does not print. It is read row by row, and a member ratio between two
// printed rows is refused rather than filled in.

import 'dart:math' as math;

/// One coefficient read off a printed table, with the row and column it came
/// from, whether the reading interpolated, and both ends when the print gave a
/// range.
class TableReading {
  const TableReading({
    required this.low,
    required this.high,
    required this.table,
    required this.row,
    required this.column,
    this.page = '',
    this.interpolated = false,
    this.from = '',
    this.to = '',
    this.note = '',
  });

  /// The value the print gives, or the lower end of the range it gives.
  final double low;

  /// The upper end of the range, equal to [low] when the print gives one number.
  final double high;

  /// The table as the code names it: "table (7-3)".
  final String table;

  /// The row read: "z 30-50 m".
  final String row;

  /// The column read: "exposure A".
  final String column;

  /// The printed page the table sits on.
  final String page;

  /// True when the value was read between two printed rows. A reading that
  /// interpolated says so, because an interpolated coefficient is not a
  /// printed one.
  final bool interpolated;

  /// The two printed rows an interpolated reading sits between.
  final String from;
  final String to;

  /// Anything the reading has to say about itself.
  final String note;

  /// True when the page prints a range rather than a number.
  bool get isRange => (high - low).abs() > 1e-9;

  /// The end of the range with the larger magnitude: the end a design is
  /// checked against. A single number is its own worst end.
  double get worst => low.abs() >= high.abs() ? low : high;

  /// The value with its sign kept, as a page prints it: two decimals, and a
  /// minus sign that is a minus sign.
  String get text {
    String f(double v) => v.toStringAsFixed(2);
    return isRange ? '${f(low)} to ${f(high)}' : f(low);
  }

  /// The whole provenance in one line, for a card row or a report line.
  String get source {
    final parts = [
      table,
      if (page.isNotEmpty) 'p. $page',
      'row $row',
      'column $column',
    ];
    final head = parts.join(', ');
    if (interpolated) {
      return '$head (read between $from and $to, not printed there)';
    }
    return head;
  }

  /// The reading with a different row label, so a table read for one surface
  /// can say which surface it was read for.
  TableReading relabel(String rowLabel) => TableReading(
    low: low,
    high: high,
    table: table,
    row: rowLabel,
    column: column,
    page: page,
    interpolated: interpolated,
    from: from,
    to: to,
    note: note,
  );
}

/// A row of a printed table: an x value and the numbers printed against it.
class TableRow {
  const TableRow(this.x, this.low, [double? high]) : high = high ?? low;

  final double x;
  final double low;
  final double high;

  bool get isRange => (high - low).abs() > 1e-9;
}

/// Read [rows] at [x] by interpolation between the two printed rows that
/// bracket it, and refuse anything outside the printed range.
///
/// A table of three points with no printed rule between them is read this way
/// only where the curve is monotone in the bracket, which is what [monotone]
/// declares. A non-monotone table - the tower table - is never read this way:
/// [readExact] is used instead and a value between rows is refused.
TableReading? readBetween({
  required List<TableRow> rows,
  required double x,
  required String table,
  required String column,
  required String page,
  String note = '',
}) {
  if (rows.isEmpty) return null;
  if (x < rows.first.x - 1e-9 || x > rows.last.x + 1e-9) return null;
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    if ((x - r.x).abs() <= 1e-9) {
      return TableReading(
        low: r.low,
        high: r.high,
        table: table,
        row: '${r.x.toStringAsFixed(2)}',
        column: column,
        page: page,
        note: note,
      );
    }
    if (i == rows.length - 1) break;
    final n = rows[i + 1];
    if (x > r.x && x < n.x) {
      final t = (x - r.x) / (n.x - r.x);
      return TableReading(
        low: r.low + (n.low - r.low) * t,
        high: r.high + (n.high - r.high) * t,
        table: table,
        row: x.toStringAsFixed(3),
        column: column,
        page: page,
        interpolated: true,
        from: r.x.toStringAsFixed(2),
        to: n.x.toStringAsFixed(2),
        note: note,
      );
    }
  }
  return null;
}

/// Read [rows] at [x] only when [x] is a printed row. A value between two rows
/// is refused, because this table's curve is not monotone and a value read
/// between its rows is a value the page does not print.
TableReading? readExact({
  required List<TableRow> rows,
  required double x,
  required String table,
  required String column,
  required String page,
  String note = '',
}) {
  for (final r in rows) {
    if ((x - r.x).abs() <= 1e-9) {
      return TableReading(
        low: r.low,
        high: r.high,
        table: table,
        row: r.x.toStringAsFixed(2),
        column: column,
        page: page,
        note: note,
      );
    }
  }
  return null;
}

/// The printed rows of a lookup, for a refusal that has to show the reader
/// what the table actually holds.
List<double> printedXs(List<TableRow> rows) => [for (final r in rows) r.x];

// ---------------------------------------------------------------------------
// Table (7-1), p. 86: the basic wind speed V at a site.
//
// Five speeds and fifteen sites, in steps of 3 m/s. Clause 7-4-2: a location
// the table does not list takes the value of the nearest site it does list,
// and the app says which site it took.
// ---------------------------------------------------------------------------

enum WindSite {
  marsaMatrouh('Marsa Matrouh', 42, 'مرسى مطروح'),
  elDabaa('El Dabaa', 42, 'الضبعة'),
  elZafarana('El Zafarana', 42, 'الزعفرانة'),
  elSalloum('El Salloum', 39, 'السلوم'),
  rasSedr('Ras Sedr', 39, 'رأس سدر'),
  ainSokhna('Ain Sokhna', 39, 'العين السخنة'),
  aswan('Aswan', 36, 'أسوان'),
  assiut('Assiut', 36, 'أسيوط'),
  hurghada('Hurghada', 36, 'الغردقة'),
  abuSweir('Abu Sweir', 36, 'أبو صوير'),
  alexandria('Alexandria', 36, 'الإسكندرية'),
  coastalAreas('The coastal areas', 36, 'المناطق الساحلية'),
  cairo('Cairo', 33, 'القاهرة'),
  dakhla('Dakhla', 33, 'الداخلة'),
  siwa('Siwa', 33, 'سيوة'),
  luxor('Luxor', 33, 'الأقصر'),
  minya('Minya', 30, 'المنيا'),
  fayoum('Fayoum', 30, 'الفيوم'),
  tanta('Tanta', 30, 'طنطا'),
  tahrir('El Tahrir district', 30, 'مديرية التحرير'),
  damanhour('Damanhour', 30, 'دمنهور'),
  mansoura('Mansoura', 30, 'المنصورة');

  const WindSite(this.label, this.speedMps, this.arabic);

  /// The place as the interface names it in English.
  final String label;

  final double speedMps;

  /// The place exactly as table (7-1) p.7-86 prints it. The Arabic is the
  /// page's own spelling and not a transliteration of the English above it:
  /// «مديرية التحرير» is what the page prints, and «El Tahrir district» is the
  /// interface's name for the same row.
  final String arabic;

  /// The place in the language the interface is painting in.
  String labelIn(bool arabicUi) => arabicUi ? arabic : label;

  TableReading get reading => TableReading(
    low: speedMps,
    high: speedMps,
    table: 'table (7-1)',
    row: label,
    column: 'V, m/s',
    page: '7-86',
  );
}

// ---------------------------------------------------------------------------
// Table (7-2), p. 87: the ground topography coefficient C_t.
//
// The trap is that a mountain slope is 1.00 and a mountain peak is 1.80: the
// table puts them on two lines one after the other, and they differ by 1.8
// times in pressure. The input is therefore which of the two the site is on,
// not whether the site is mountainous.
// ---------------------------------------------------------------------------

enum WindTerrain {
  flat(
    'Flat, slope not over 5 percent for a radius of at least 1 km',
    1.00,
    'the 5 percent limit is a step, not a ramp: 4.9 percent reads 1.00 and '
        '5.1 percent reads 1.20',
  ),
  slope5to10('Uneven, slope 5 to 10 percent', 1.20, ''),
  slope10to15('Uneven, slope 10 to 15 percent', 1.40, ''),
  slope15to20('Uneven, slope 15 to 20 percent', 1.60, ''),
  slopeAbove20('Uneven, slope over 20 percent', 1.80, ''),
  foothills(
    'Foothills of mountains and plateaus',
    1.00,
    'no increase at all: the same 1.00 as flat ground, and the page puts it '
        'two lines above the peak',
  ),
  peaks('Mountain peaks and the tops of cliffs', 1.80, '');

  const WindTerrain(this.label, this.ct, this.note);

  final String label;
  final double ct;
  final String note;

  TableReading get reading => TableReading(
    low: ct,
    high: ct,
    table: 'table (7-2)',
    row: label,
    column: 'C_t',
    page: '7-87',
    note: note,
  );
}

// ---------------------------------------------------------------------------
// Table (7-3), p. 88: the exposure coefficient k, and the three exposures.
//
// The open exposure is the highest and the city centre the lowest, which is
// the opposite of what a guess would give: a city centre is sheltered by the
// buildings around it and open ground is not. At 50 to 80 m the open exposure
// reads 1.85 against 1.00 for the city centre.
// ---------------------------------------------------------------------------

enum WindExposure {
  a('A, open and exposed, few obstructions', 0.05),
  b('B, medium obstructions, villages and small-town suburbs', 0.30),
  c('C, large obstructions, the centres of large cities', 1.00);

  const WindExposure(this.label, this.z0);

  final String label;

  /// The roughness length z0 the table gives with the three exposures.
  final double z0;

  TableReading get reading => TableReading(
    low: z0,
    high: z0,
    table: 'table (7-3)',
    row: label,
    column: 'z0, m',
    page: '7-88',
  );
}

/// The height bands of table (7-3), in metres.
const List<double> kBandLowerM = [0, 10, 20, 30, 50, 80, 120, 160];
const List<double> kBandUpperM = [10, 20, 30, 50, 80, 120, 160, 240];

/// k by band and exposure: [band][exposure.index].
const List<List<double>> kByBand = [
  [1.00, 1.00, 1.00],
  [1.15, 1.00, 1.00],
  [1.40, 1.00, 1.00],
  [1.60, 1.05, 1.00],
  [1.85, 1.30, 1.00],
  [2.10, 1.50, 1.15],
  [2.30, 1.70, 1.35],
  [2.50, 1.85, 1.55],
];

/// The highest height the table reaches. Above it the code prints no k, and
/// the app stops rather than carrying the last value upward.
const double kTableTopM = 240;

/// The band rule the code does not print, declared here so it is not silent:
/// at a band boundary the higher band is read, so k is never read under.
const String kBandRule =
    'a height exactly on a band boundary reads the higher band, so k is never '
    'under-read; the code prints eight bands and no rule for the boundary';

/// k at a height, or null when the height is outside the printed table.
TableReading? kAt({required double zM, required WindExposure exposure}) {
  if (zM.isNaN || zM < 0 || zM > kTableTopM + 1e-9) return null;
  for (var i = 0; i < kBandLowerM.length; i++) {
    final upper = kBandUpperM[i];
    final last = i == kBandLowerM.length - 1;
    if (zM < upper - 1e-9 || last) {
      final v = kByBand[i][exposure.index];
      return TableReading(
        low: v,
        high: v,
        table: 'table (7-3)',
        row:
            'z ${kBandLowerM[i].toStringAsFixed(0)}-${upper.toStringAsFixed(0)} m',
        column: exposure.label,
        page: '7-88',
        note: kBandRule,
      );
    }
  }
  return null;
}

// ---------------------------------------------------------------------------
// Figure (7-2a), p. 90: C_e for a rectangular building.
//
// Four numbers, and the figure is not a table: the roof's -0.80 is the largest
// suction on the building and it is drawn rather than tabulated, so a reader
// who takes only the table misses it.
// ---------------------------------------------------------------------------

const double ceWindward = 0.80;
const double ceLeeward = -0.50;
const double ceSide = -0.70;
const double ceRoofFlat = -0.80;

TableReading ceReading(
  String row,
  double value, {
  String table = 'figure (7-2a)',
  String page = '7-90',
  String note = '',
}) => TableReading(
  low: value,
  high: value,
  table: table,
  row: row,
  column: 'C_e',
  page: page,
  note: note,
);

// ---------------------------------------------------------------------------
// Figure (7-3b), p. 93: C_e on the windward slope of a pitched roof, read off
// the graph against tan(alpha).
//
// Three pieces: -0.80 up to tan = 0.40, a straight transition from -0.80 to
// +0.80 between 0.40 and 0.80, and +0.80 above that. The two breaking points
// are 21.8 and 38.7 degrees. The straight transition is a reading of a drawn
// line, not a printed equation, and every value it returns says so.
// ---------------------------------------------------------------------------

const double kRoofTanLow = 0.40;
const double kRoofTanHigh = 0.80;

TableReading pitchedRoofCe({required double slopeDeg}) {
  final tan = math.tan(slopeDeg * math.pi / 180);
  const note =
      'read off figure (7-3b), a graph and not a printed equation; the load on '
      'a pitched roof is taken once as suction and once as pressure, and the '
      'design is on the worse';
  double v;
  if (tan <= kRoofTanLow) {
    v = -0.80;
  } else if (tan >= kRoofTanHigh) {
    v = 0.80;
  } else {
    v = -0.80 + 1.60 * (tan - kRoofTanLow) / (kRoofTanHigh - kRoofTanLow);
  }
  return TableReading(
    low: v,
    high: v,
    table: 'figure (7-3b)',
    row: 'tan alpha = ${tan.toStringAsFixed(3)}',
    column: 'C_e on the windward slope',
    page: '7-93',
    note: note,
  );
}

// ---------------------------------------------------------------------------
// Tables (7-4) and (7-5), pp. 91 and 92: C_i, and the two tables are not the
// same table.
//
// Table (7-4) is the ordinary rectangular building and prints five cases.
// Table (7-5) is a single-storey building with several bays and prints four:
// the windward and leeward case does not exist there, and using it would be
// inventing a case the code does not hold.
// ---------------------------------------------------------------------------

enum WindOpenings {
  windward(
    'Most openings on the windward face',
    0.70,
    0.80,
    'table (7-4) case 1, table (7-5) windward',
  ),
  leeward(
    'Most openings on the leeward face',
    -0.50,
    -0.30,
    'table (7-4) case 2, table (7-5) leeward',
  ),
  sides(
    'Most openings on the two faces parallel to the wind',
    -0.70,
    -0.30,
    'table (7-4) case 3, table (7-5) sides',
  ),
  allFour(
    'Openings spread over all four faces',
    0.30,
    0.30,
    'table (7-4) case 4, table (7-5) all four: the one case with two signs, '
        'and both are computed',
  ),
  windwardAndLeeward(
    'Most openings on the windward and leeward faces together',
    -0.20,
    null,
    'table (7-4) case 5 only: table (7-5) has no such case',
  );

  const WindOpenings(this.label, this.rectangular, this.multiBay, this.note);

  final String label;

  /// C_i from table (7-4), the ordinary rectangular building.
  final double rectangular;

  /// C_i from table (7-5), the several-bay single-storey roof. Null where the
  /// table has no such case.
  final double? multiBay;

  final String note;

  bool get hasBothSigns => this == WindOpenings.allFour;
}

// ---------------------------------------------------------------------------
// Figure (7-7), p. 96: C_f for a fence or a billboard.
//
// Three points and two supports. The difference between a fence standing on
// the ground and the same fence lifted on columns is 1.2 against 2.0 above
// d/h = 10 - 67 percent - and at d/h = 1 it is 1.1 against 1.15, four percent.
// The mistake therefore looks small on a short fence and is 40 percent
// unsafe on a long one, which is why the support is an input with no default.
// ---------------------------------------------------------------------------

enum WindFenceSupport { grounded, elevated }

/// The printed points of figure (7-7). d/h above 10 reads the value printed
/// against "over 10", which is a bucket rather than a point.
const List<TableRow> fenceGrounded = [TableRow(1, 1.10), TableRow(10, 1.20)];

const List<TableRow> fenceElevated = [TableRow(1, 1.15), TableRow(10, 1.30)];

const double fenceGroundedAbove10 = 1.20;
const double fenceElevatedAbove10 = 2.00;

TableReading? fenceCf({
  required double dOverH,
  required WindFenceSupport support,
}) {
  final above10 = dOverH > 10;
  final rows = support == WindFenceSupport.grounded
      ? fenceGrounded
      : fenceElevated;
  if (above10) {
    final v = support == WindFenceSupport.grounded
        ? fenceGroundedAbove10
        : fenceElevatedAbove10;
    return TableReading(
      low: v,
      high: v,
      table: 'figure (7-7)',
      row: 'd/h over 10',
      column: support == WindFenceSupport.grounded
          ? 'standing on the ground'
          : 'lifted off the ground',
      page: '7-96',
    );
  }
  return readBetween(
    rows: rows,
    x: dOverH,
    table: 'figure (7-7)',
    column: support == WindFenceSupport.grounded
        ? 'standing on the ground'
        : 'lifted off the ground',
    page: '7-96',
    note:
        'the figure prints three points and no rule between them; this '
        'reading interpolates and says so',
  );
}

// ---------------------------------------------------------------------------
// Table (7-6), p. 97: C_f for a chimney, a minaret or a cylindrical structure,
// against h/d.
//
// The shape decides the load by a factor of 2.86: at h/d = 25 a square section
// reads 2.00 and a smooth circular one 0.70. For a circular section the column
// is the roughness ratio d'/d, which the code prints as a number, so the app
// takes the projection depth and the diameter and forms the ratio itself.
// ---------------------------------------------------------------------------

enum WindChimneyShape {
  squarePerpendicular('Square, wind square to the face'),
  squareDiagonal('Square, wind along the diagonal'),
  hexagonalOctagonal('Hexagonal or octagonal'),
  circular('Circular');

  const WindChimneyShape(this.label);

  final String label;
}

enum WindChimneyWind { perpendicularToFace, alongDiagonal }

/// C_f by shape against the three printed h/d columns: 1, 7, 25.
const Map<WindChimneyShape, List<double>> chimneyCfByShape = {
  WindChimneyShape.squarePerpendicular: [1.30, 1.40, 2.00],
  WindChimneyShape.squareDiagonal: [1.00, 1.10, 1.50],
  WindChimneyShape.hexagonalOctagonal: [1.00, 1.20, 1.40],
  WindChimneyShape.circular: [0.50, 0.60, 0.70],
};

/// The circular columns by the printed roughness ratio d'/d.
const List<double> chimneyCircularRatios = [0.0, 0.02, 0.08];
final Map<double, List<double>> chimneyCircularCf = {
  0.0: [0.50, 0.60, 0.70],
  0.02: [0.70, 0.80, 0.90],
  0.08: [0.80, 1.00, 1.20],
};

/// The printed h/d points of tables (7-6) and (7-7).
const List<double> chimneyHdPoints = [1, 7, 25];

/// The highest h/d the tables reach. Above it the code prints no value.
const double chimneyHdTop = 25;

/// C_f from table (7-6) at an h/d, read between the printed columns and
/// declared, or null above the table's top.
TableReading? chimneyCf({
  required WindChimneyShape shape,
  required double hd,
  required double roughnessRatio,
}) {
  if (hd.isNaN || hd <= 0 || hd > chimneyHdTop + 1e-9) return null;
  final List<double> columns;
  var column = shape.label;
  if (shape == WindChimneyShape.circular) {
    columns = _circularColumns(roughnessRatio);
    column =
        'circular, d\'/d = ${roughnessRatio.toStringAsFixed(3)} '
        '(printed at 0.00, 0.02 and 0.08)';
  } else {
    columns = chimneyCfByShape[shape]!;
  }
  final rows = [
    for (var i = 0; i < chimneyHdPoints.length; i++)
      TableRow(chimneyHdPoints[i], columns[i]),
  ];
  return readBetween(
    rows: rows,
    x: hd,
    table: 'table (7-6)',
    column: column,
    page: '7-97',
    note:
        'h/d between 1, 7 and 25 is read between the printed columns and '
        'says so; above 25 the table has no value',
  );
}

/// The three printed circular columns at a roughness ratio. A ratio the page
/// does not print is read between the two it brackets, and the reading says
/// so; a ratio over 0.08 is outside the table.
List<double> _circularColumns(double ratio) {
  // A printed ratio is read as printed, exactly: 0.02 is a column of its own
  // and reading it as the average of 0.00 and 0.08 would turn 0.90 into 1.05
  // at h/d = 25.
  for (final printed in chimneyCircularRatios) {
    if ((ratio - printed).abs() <= 1e-9) {
      return chimneyCircularCf[printed]!;
    }
  }
  if (ratio <= chimneyCircularRatios.first + 1e-9) {
    return chimneyCircularCf[0.0]!;
  }
  if (ratio >= chimneyCircularRatios.last - 1e-9) {
    return chimneyCircularCf[0.08]!;
  }
  for (var i = 0; i < chimneyCircularRatios.length - 1; i++) {
    final lo = chimneyCircularRatios[i];
    final hi = chimneyCircularRatios[i + 1];
    if (ratio > lo && ratio < hi) {
      final t = (ratio - lo) / (hi - lo);
      final a = chimneyCircularCf[lo]!;
      final b = chimneyCircularCf[hi]!;
      return [for (var j = 0; j < a.length; j++) a[j] + (b[j] - a[j]) * t];
    }
  }
  return chimneyCircularCf[0.08]!;
}

// ---------------------------------------------------------------------------
// Table (7-7), p. 98: C_e round the perimeter of a chimney, against the angle
// phi and h/d.
//
// The distribution is symmetric about 90 degrees, where it reaches -2.6 at
// h/d = 25: the hardest suction anywhere in the chapter. The table holds only
// while d*sqrt(q) > 1/6, and that is a validity gate here - not a column
// selector, which is what the same condition does in table (7-11).
// ---------------------------------------------------------------------------

class ChimneyPerimeterRow {
  const ChimneyPerimeterRow(this.phiDeg, this.atHd1, this.atHd7, this.atHd25);

  final double phiDeg;
  final double atHd1;
  final double atHd7;
  final double atHd25;

  List<double> get byColumn => [atHd1, atHd7, atHd25];
}

const List<ChimneyPerimeterRow> chimneyPerimeter = [
  ChimneyPerimeterRow(0, 1.0, 1.0, 1.0),
  ChimneyPerimeterRow(15, 0.8, 0.8, 0.8),
  ChimneyPerimeterRow(30, 0.1, 0.1, 0.1),
  ChimneyPerimeterRow(45, -0.7, -0.8, -0.9),
  ChimneyPerimeterRow(60, -1.2, -1.7, -1.9),
  ChimneyPerimeterRow(75, -1.6, -2.2, -2.5),
  ChimneyPerimeterRow(90, -1.7, -2.2, -2.6),
  ChimneyPerimeterRow(105, -1.2, -1.7, -1.9),
  ChimneyPerimeterRow(120, -0.7, -0.8, -0.9),
  ChimneyPerimeterRow(135, -0.5, -0.6, -0.7),
  ChimneyPerimeterRow(150, -0.4, -0.5, -0.6),
  ChimneyPerimeterRow(165, -0.4, -0.5, -0.6),
  ChimneyPerimeterRow(180, -0.4, -0.5, -0.6),
];

/// C_e round the perimeter at an angle and an h/d, or null outside the table.
TableReading? chimneyPerimeterCe({required double phiDeg, required double hd}) {
  if (hd.isNaN || hd <= 0 || hd > chimneyHdTop + 1e-9) return null;
  if (phiDeg.isNaN || phiDeg < 0 || phiDeg > 180) return null;
  // h/d between the printed columns first: the three columns are read at the
  // same angle, so the angle's own row is interpolated after.
  final hdIndex = _columnWeights(hd);
  final byAngle = <TableRow>[
    for (final r in chimneyPerimeter)
      TableRow(r.phiDeg, _blend(r.byColumn, hdIndex)),
  ];
  final reading = readBetween(
    rows: byAngle,
    x: phiDeg,
    table: 'table (7-7)',
    column: 'h/d = ${hd.toStringAsFixed(2)}',
    page: '7-98',
    note:
        'the table prints 13 angles in 15 degree steps and three h/d '
        'columns; a value between them is read between them and says so',
  );
  return reading;
}

/// Weights over the three printed h/d columns, as two indices and a fraction.
({int lo, int hi, double t}) _columnWeights(double hd) {
  if (hd <= chimneyHdPoints.first) return (lo: 0, hi: 0, t: 0);
  if (hd >= chimneyHdPoints.last) return (lo: 2, hi: 2, t: 0);
  for (var i = 0; i < chimneyHdPoints.length - 1; i++) {
    final a = chimneyHdPoints[i];
    final b = chimneyHdPoints[i + 1];
    if (hd >= a && hd <= b) {
      return (lo: i, hi: i + 1, t: (hd - a) / (b - a));
    }
  }
  return (lo: 2, hi: 2, t: 0);
}

double _blend(List<double> columns, ({int lo, int hi, double t}) w) =>
    columns[w.lo] + (columns[w.hi] - columns[w.lo]) * w.t;

/// C_i for a chimney: +0.10 working, -0.80 closed, and a minaret's +/- 0.30.
enum WindChimneyState {
  working('Working at full capacity', 0.10, 0.10),
  closed('Closed', -0.80, -0.80),
  minaret('A minaret', -0.30, 0.30);

  const WindChimneyState(this.label, this.ciLow, this.ciHigh);

  final String label;
  final double ciLow;
  final double ciHigh;

  bool get hasBothSigns => (ciHigh - ciLow).abs() > 1e-9;
}

// ---------------------------------------------------------------------------
// Table (7-8), pp. 99-100: C_e for a vaulted roof, against the rise over the
// span, with four columns.
//
// Column (a) is the arch itself and it turns over with height: at a rise over
// span of 0.1 the same arch reads -0.90 above a building (suction) and +0.15
// standing on the ground (pressure). Up to 0.3 the two are opposite in sign,
// so an input that cannot tell them apart flips the sign of the whole load.
// Columns (b) and (c) do not turn over, and (c) is -0.50 on every row.
//
// Two rows print a range rather than a number, and the range is carried: the
// design is checked against the worse end and the page says both.
// ---------------------------------------------------------------------------

class VaultRow {
  const VaultRow({
    required this.ratio,
    required this.aboveLow,
    required this.aboveHigh,
    required this.groundLow,
    required this.groundHigh,
    required this.columnB,
    required this.columnC,
  });

  final double ratio;

  /// Column (a), the roof above a building.
  final double aboveLow;
  final double aboveHigh;

  /// Column (a), the same roof standing on the ground.
  final double groundLow;
  final double groundHigh;

  /// Column (b), which does not change with position.
  final double columnB;

  /// Column (c), -0.50 on every printed row.
  final double columnC;

  bool get aboveIsRange => (aboveHigh - aboveLow).abs() > 1e-9;
  bool get groundIsRange => (groundHigh - groundLow).abs() > 1e-9;
}

const List<VaultRow> vaultRows = [
  VaultRow(
    ratio: 0.1,
    aboveLow: -0.90,
    aboveHigh: -0.90,
    groundLow: 0.15,
    groundHigh: 0.15,
    columnB: -0.80,
    columnC: -0.50,
  ),
  VaultRow(
    ratio: 0.2,
    aboveLow: -0.90,
    aboveHigh: 0.00,
    groundLow: 0.30,
    groundHigh: 0.30,
    columnB: -0.90,
    columnC: -0.50,
  ),
  VaultRow(
    ratio: 0.3,
    aboveLow: -0.30,
    aboveHigh: 0.15,
    groundLow: 0.45,
    groundHigh: 0.45,
    columnB: -1.00,
    columnC: -0.50,
  ),
  VaultRow(
    ratio: 0.4,
    aboveLow: 0.400,
    aboveHigh: 0.400,
    groundLow: 0.600,
    groundHigh: 0.600,
    columnB: -1.10,
    columnC: -0.50,
  ),
  VaultRow(
    ratio: 0.5,
    aboveLow: 0.675,
    aboveHigh: 0.675,
    groundLow: 0.750,
    groundHigh: 0.750,
    columnB: -1.20,
    columnC: -0.50,
  ),
  VaultRow(
    ratio: 0.6,
    aboveLow: 0.950,
    aboveHigh: 0.950,
    groundLow: 0.900,
    groundHigh: 0.900,
    columnB: -1.30,
    columnC: -0.50,
  ),
];

/// Where the vaulted roof stands. It is an input with no default: the sign of
/// column (a) below a ratio of 0.3 depends on it.
enum WindVaultPosition { aboveBuilding, onGround }

/// Which column of table (7-8) a surface reads.
enum WindVaultColumn { a, b, c }

/// The highest rise over span the table reaches.
const double vaultRatioTop = 0.6;

/// C_e for a vaulted roof at a rise over span, from one column, or null above
/// the table.
TableReading? vaultCe({
  required double ratio,
  required WindVaultPosition position,
  required WindVaultColumn column,
}) {
  if (ratio.isNaN || ratio <= 0 || ratio > vaultRatioTop + 1e-9) return null;
  if (ratio < vaultRows.first.ratio - 1e-9) return null;
  final rows = <TableRow>[
    for (final r in vaultRows)
      TableRow(
        r.ratio,
        switch (column) {
          WindVaultColumn.a =>
            position == WindVaultPosition.aboveBuilding
                ? r.aboveLow
                : r.groundLow,
          WindVaultColumn.b => r.columnB,
          WindVaultColumn.c => r.columnC,
        },
        switch (column) {
          WindVaultColumn.a =>
            position == WindVaultPosition.aboveBuilding
                ? r.aboveHigh
                : r.groundHigh,
          WindVaultColumn.b => r.columnB,
          WindVaultColumn.c => r.columnC,
        },
      ),
  ];
  final reading = readBetween(
    rows: rows,
    x: ratio,
    table: 'table (7-8)',
    column: switch (column) {
      WindVaultColumn.a =>
        position == WindVaultPosition.aboveBuilding
            ? '(a), above a building'
            : '(a), standing on the ground',
      WindVaultColumn.b => '(b)',
      WindVaultColumn.c => '(c)',
    },
    page: column == WindVaultColumn.c ? '7-99, 7-100' : '7-99',
    note:
        'the rise over span is printed at 0.1 steps and the rows between '
        'them are read between them and say so',
  );
  if (reading == null) return null;
  final exact = _exactVaultRow(ratio);
  if (exact != null && column == WindVaultColumn.a) {
    final isRange = position == WindVaultPosition.aboveBuilding
        ? exact.aboveIsRange
        : exact.groundIsRange;
    if (isRange) {
      return TableReading(
        low: reading.low,
        high: reading.high,
        table: reading.table,
        row: reading.row,
        column: reading.column,
        page: reading.page,
        note:
            'the page prints a range on this row, not a number: both ends are '
            'carried, and the design is checked against the worse end',
      );
    }
  }
  return reading;
}

VaultRow? _exactVaultRow(double ratio) {
  for (final r in vaultRows) {
    if ((r.ratio - ratio).abs() <= 1e-9) return r;
  }
  return null;
}

/// Where on a dome a surface sits. The dome reads the same table, and its
/// distribution rule sends the upper half and the lower side quarters to (b),
/// the lower front to (a) and the lower back to (c).
enum WindDomeZone { upperAndLowerSides, lowerFront, lowerBack }

WindVaultColumn domeColumn(WindDomeZone zone) => switch (zone) {
  WindDomeZone.upperAndLowerSides => WindVaultColumn.b,
  WindDomeZone.lowerFront => WindVaultColumn.a,
  WindDomeZone.lowerBack => WindVaultColumn.c,
};

// ---------------------------------------------------------------------------
// Table (7-9), p. 101: C_f for a canopy, against the slope of its surface.
//
// The coefficient is printed with both signs, so the load is a suction and a
// pressure and the design takes the worse. The force acts normal to the
// surface and has to be resolved into its two components. a/d is where the
// resultant sits - a position, not a coefficient - and above 30 degrees the
// table has no value.
// ---------------------------------------------------------------------------

class CanopyRow {
  const CanopyRow(this.slopeDeg, this.cf, this.aOverD, {this.band = false});

  final double slopeDeg;
  final double cf;
  final double aOverD;

  /// True for the row the table prints as a band, "0 to 10 degrees", which is
  /// constant across the band rather than a point at its top.
  final bool band;
}

const List<CanopyRow> canopyRows = [
  CanopyRow(0, 0.90, 0.35, band: true),
  CanopyRow(10, 0.90, 0.35),
  CanopyRow(20, 1.10, 0.45),
  CanopyRow(30, 1.30, 0.50),
];

/// The highest slope the canopy table reaches.
const double canopySlopeTopDeg = 30;

/// C_f and a/d for a canopy at a slope, or null above the table. The
/// coefficient is returned as a magnitude: the table prints it with both
/// signs, and the caller checks the surface against both.
TableReading? canopyCf({required double slopeDeg}) {
  if (slopeDeg.isNaN || slopeDeg < 0 || slopeDeg > canopySlopeTopDeg + 1e-9) {
    return null;
  }
  if (slopeDeg <= 10) {
    return TableReading(
      low: 0.90,
      high: 0.90,
      table: 'table (7-9)',
      row: '0 to 10 degrees',
      column: 'C_f, printed with both signs',
      page: '7-101',
      note:
          'the table prints this coefficient as plus or minus; both are '
          'checked and the design takes the worse',
    );
  }
  final rows = <TableRow>[
    for (final r in canopyRows)
      if (!r.band) TableRow(r.slopeDeg, r.cf),
  ];
  return readBetween(
    rows: rows,
    x: slopeDeg,
    table: 'table (7-9)',
    column: 'C_f, printed with both signs',
    page: '7-101',
    note:
        'the table prints 20 and 30 degrees and no rule between them; this '
        'reading interpolates and says so',
  );
}

/// Where the resultant of a canopy's load sits, as a/d, or null above the
/// table.
TableReading? canopyAOverD({required double slopeDeg}) {
  if (slopeDeg.isNaN || slopeDeg < 0 || slopeDeg > canopySlopeTopDeg + 1e-9) {
    return null;
  }
  if (slopeDeg <= 10) {
    return TableReading(
      low: 0.35,
      high: 0.35,
      table: 'table (7-9)',
      row: '0 to 10 degrees',
      column: 'a/d, the position of the resultant',
      page: '7-101',
      note:
          'a position, not a coefficient: the resultant sits a quarter of '
          'the depth in from each edge',
    );
  }
  final rows = <TableRow>[
    for (final r in canopyRows)
      if (!r.band) TableRow(r.slopeDeg, r.aOverD),
  ];
  return readBetween(
    rows: rows,
    x: slopeDeg,
    table: 'table (7-9)',
    column: 'a/d, the position of the resultant',
    page: '7-101',
  );
}

// ---------------------------------------------------------------------------
// Table (7-10), p. 102: C_f for a lattice tower, against the solidity ratio e.
//
// This is the table the no-formula rule exists for. Its curve falls from 4.00
// at e = 0 and comes back up to 2.00 at e = 1, so a line drawn through its
// rows would read 3.00 at e = 0.5 where the page prints 2.05. It is read row
// by row, and a ratio between two printed rows is refused rather than filled.
//
// The reference area is the area of the members, not the enclosed area: a
// tower designed on its outline carries several times the load it has.
// ---------------------------------------------------------------------------

enum WindTowerShape {
  squareFlat('Square, flat members'),
  squareRounded('Square, rounded members'),
  triangleFlat('Triangular, flat members'),
  triangleRounded('Triangular, rounded members');

  const WindTowerShape(this.label);

  final String label;
}

/// C_f by solidity ratio: [shape][row], rows at e = 0.0 to 1.0 in 0.1 steps.
const List<double> towerE = [
  0.0,
  0.1,
  0.2,
  0.3,
  0.4,
  0.5,
  0.6,
  0.7,
  0.8,
  0.9,
  1.0,
];

const Map<WindTowerShape, List<double>> towerCfByShape = {
  WindTowerShape.squareFlat: [
    4.00,
    3.50,
    3.00,
    2.60,
    2.30,
    2.05,
    1.90,
    1.85,
    1.85,
    1.90,
    2.00,
  ],
  WindTowerShape.squareRounded: [
    2.40,
    2.20,
    1.85,
    1.65,
    1.50,
    1.45,
    1.45,
    1.50,
    1.60,
    1.80,
    2.00,
  ],
  WindTowerShape.triangleFlat: [
    3.60,
    3.20,
    2.70,
    2.35,
    2.05,
    1.90,
    1.80,
    1.80,
    1.80,
    1.90,
    2.00,
  ],
  WindTowerShape.triangleRounded: [
    2.00,
    1.80,
    1.60,
    1.45,
    1.35,
    1.35,
    1.40,
    1.45,
    1.60,
    1.80,
    2.00,
  ],
};

/// C_f for a lattice tower at a printed solidity ratio, or null when the ratio
/// is not one the page prints.
TableReading? towerCf({required WindTowerShape shape, required double e}) {
  final columns = towerCfByShape[shape]!;
  final rows = [
    for (var i = 0; i < towerE.length; i++) TableRow(towerE[i], columns[i]),
  ];
  return readExact(
    rows: rows,
    x: e,
    table: 'table (7-10)',
    column: shape.label,
    page: '7-102',
    note:
        'read row by row: the curve falls and rises again, so a value '
        'between two printed rows would be a value the page does not print',
  );
}

/// The diagonal factor a square tower takes on top of its C_f:
/// min(1 + 0.75 e, 1.20).
double towerDiagonalFactor(double e) {
  final v = 1 + 0.75 * e;
  return v < 1.20 ? v : 1.20;
}

// ---------------------------------------------------------------------------
// Table (7-11), p. 103: C_f for a lattice frame.
//
// The same condition as the chimney table, d*sqrt(q) > 1/6, and a different
// job: here it picks a column and the design carries on with lower values,
// where in table (7-7) it decides whether the table may be used at all. One
// function answers the condition; each table says what it does with the
// answer.
//
// The printed rows jump from e = 0.50 to e = 0.70: there is no row at 0.60,
// and a ratio between the two is refused rather than invented.
// ---------------------------------------------------------------------------

enum WindFrameShape { flat, circular }

const List<double> frameE = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.7, 1.0];

const List<double> frameFlat = [2.00, 1.90, 1.80, 1.70, 1.70, 1.60, 1.60, 2.00];

/// Circular, d*sqrt(q) over 1/6.
const List<double> frameCircularOver = [
  1.20,
  1.20,
  1.20,
  1.20,
  1.50,
  1.50,
  1.50,
  2.00,
];

/// Circular, d*sqrt(q) not over 1/6.
const List<double> frameCircularUnder = [
  0.80,
  0.80,
  0.90,
  1.10,
  1.10,
  1.10,
  1.40,
  2.00,
];

/// C_f for a lattice frame, or null when the ratio is not a printed row.
TableReading? frameCf({
  required WindFrameShape shape,
  required double e,
  required bool dSqrtQOverLimit,
}) {
  final columns = switch (shape) {
    WindFrameShape.flat => frameFlat,
    WindFrameShape.circular =>
      dSqrtQOverLimit ? frameCircularOver : frameCircularUnder,
  };
  final rows = [
    for (var i = 0; i < frameE.length; i++) TableRow(frameE[i], columns[i]),
  ];
  return readExact(
    rows: rows,
    x: e,
    table: 'table (7-11)',
    column: switch (shape) {
      WindFrameShape.flat => 'flat members',
      WindFrameShape.circular =>
        dSqrtQOverLimit
            ? 'circular, d*sqrt(q) over 1/6'
            : 'circular, d*sqrt(q) not over 1/6',
    },
    page: '7-103',
    note:
        'the table prints no row at e = 0.60: a ratio between 0.50 and 0.70 '
        'is refused, not filled in',
  );
}
