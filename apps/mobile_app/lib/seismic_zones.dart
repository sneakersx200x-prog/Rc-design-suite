// The seismic zone of every city ECP 201 (2012) lists, table (8-2-b) p.119,
// with the design ground acceleration of each zone from table (8-2-a) p.116.
//
// Generated from docs/references/seismic-zones.json, which is the record of
// the page read: 38 rows, each with its governorate, city, zone and a_g. The
// zone is the table's, not the map's - clause 8-4-1 p.117 puts the map's
// contours in cm/s^2 and the table in multiples of g, and the table is what
// the worked example in the chapter uses.

/// One row of table (8-2-b) p.119.
class SeismicZoneEntry {
  const SeismicZoneEntry(this.governorate, this.city, this.zone);

  /// The governorate as the table prints it (Arabic).
  final String governorate;

  /// The city as the table prints it, or null where the table names the
  /// governorate alone.
  final String? city;

  /// The cell exactly as the table prints it: '1' .. '5a' .. '5b', and '3,2'
  /// for the two governorates that hold more than one zone (p.119).
  final String zone;

  /// The zones the cell names. One for most rows; two for الجيزة and
  /// شمال سيناء, where the table prints «٣،٢» and leaves the choice inside the
  /// governorate to the specific site.
  List<String> get zones => [
    for (final z in zone.split(','))
      if (z.trim().isNotEmpty) z.trim(),
  ];

  /// True where the table prints more than one zone for the row.
  bool get multiZone => zones.length > 1;

  /// The design ground acceleration of this row in g, or null where a zone it
  /// names has no value in table (8-2-a) p.116.
  ///
  /// A row that names two zones has no single value in the table. The
  /// governing one - the higher - is taken, which is what clause 8-4-1-4
  /// p.117 asks for ("designed on the maximum design ground acceleration"),
  /// and the engine says so in a note every time it happens.
  double? get agG {
    double? highest;
    for (final z in zones) {
      final a = kZoneAg[z];
      if (a == null) return null;
      if (highest == null || a > highest) highest = a;
    }
    return highest;
  }

  @override
  String toString() => '${city ?? governorate} - $zone';
}

/// Table (8-2-a) p.116: the design ground acceleration of each zone, in g.
/// The table has six rows; clause 8-4-1 p.116 says five zones.
const Map<String, double> kZoneAg = {
  '1': 0.1,
  '2': 0.125,
  '3': 0.15,
  '4': 0.2,
  '5a': 0.25,
  '5b': 0.3,
};

/// Table (8-2-b) p.119, in the order the page prints it.
const List<SeismicZoneEntry> kSeismicZones = [
  SeismicZoneEntry('أسوان', 'إدفو', '1'),
  SeismicZoneEntry('أسوان', 'كوم امبو', '2'),
  SeismicZoneEntry('أسوان', 'أسوان', '3'),
  SeismicZoneEntry('أسيوط', null, '1'),
  SeismicZoneEntry('الإسكندرية', 'الإسكندرية', '2'),
  SeismicZoneEntry('الإسماعيلية', null, '3'),
  SeismicZoneEntry('الأقصر', null, '1'),
  SeismicZoneEntry(
    'البحر الأحمر',
    'القصير وحلايب وشلاتين والمدن جنوب سفاجا وبمرحى 40 كم وبمحاذاة البحر الأحمر',
    '3',
  ),
  SeismicZoneEntry('البحر الأحمر', 'رأس غارب - سفاجا', '4'),
  SeismicZoneEntry('البحر الأحمر', 'الغردقة', '5a'),
  SeismicZoneEntry('البحر الأحمر', 'جزيرة شدوان', '5b'),
  SeismicZoneEntry('البحيرة', null, '2'),
  SeismicZoneEntry('الجيزة', null, '3,2'),
  SeismicZoneEntry('الدقهلية', null, '2'),
  SeismicZoneEntry('السويس', 'السويس', '3'),
  SeismicZoneEntry('الشرقية', 'بلبيس - أبو حماد - العاشر من رمضان', '2'),
  SeismicZoneEntry('الشرقية', 'باقى المحافظة', '3'),
  SeismicZoneEntry('الغربية', null, '2'),
  SeismicZoneEntry('الفيوم', null, '3'),
  SeismicZoneEntry('القاهرة', null, '3'),
  SeismicZoneEntry('القليوبية', 'كفر شكر', '2'),
  SeismicZoneEntry('القليوبية', 'باقى المحافظة', '3'),
  SeismicZoneEntry('المنوفية', null, '2'),
  SeismicZoneEntry('المنيا', null, '1'),
  SeismicZoneEntry('الوادى الجديد', null, '1'),
  SeismicZoneEntry('بنى سويف', 'الواسطى', '3'),
  SeismicZoneEntry('بنى سويف', 'باقى المحافظة', '2'),
  SeismicZoneEntry('بورسعيد', null, '3'),
  SeismicZoneEntry('جنوب سيناء', 'أبو رديس، رأس سدر', '3'),
  SeismicZoneEntry('جنوب سيناء', 'دهب، طور سيناء', '4'),
  SeismicZoneEntry('جنوب سيناء', 'شرم الشيخ ونويبع', '5a'),
  SeismicZoneEntry('جنوب سيناء', 'طابا', '5b'),
  SeismicZoneEntry('دمياط', null, '2'),
  SeismicZoneEntry('سوهاج', null, '1'),
  SeismicZoneEntry('شمال سيناء', null, '3,2'),
  SeismicZoneEntry('قنا', null, '1'),
  SeismicZoneEntry('كفر الشيخ', null, '2'),
  SeismicZoneEntry('مرسى مطروح', 'مرسى مطروح، السلوم', '2'),
];

/// The row for a place, by city first and governorate second, because the
/// table names a governorate alone where it lists no city.
SeismicZoneEntry? seismicZoneOf(String place) {
  final name = place.trim();
  for (final row in kSeismicZones) {
    if (row.city == name) return row;
  }
  for (final row in kSeismicZones) {
    if (row.city == null && row.governorate == name) return row;
  }
  return null;
}

/// The design ground acceleration for a place, in g, or null when the
/// table does not list it. Null is not zero: a place the table does not
/// name is read from the map (figure 8-1 p.118), which this module does not
/// digitise.
///
/// A row that names two zones answers with the governing one - see
/// [SeismicZoneEntry.agG].
double? seismicAgOf(String place) {
  final row = seismicZoneOf(place);
  return row?.agG;
}
