// The place record the project holds.
//
// One screen answers three questions from one pick, so the pick has to outlive
// the screen: the wind page reads the site from it, the seismic page reads the
// place, and the report set can print the three readings without the screen
// being open. A blob under one key, the same shape the seismic and wind pages
// use, for the same reason.
//
// What is stored is what the engineer chose and what he typed, never a number
// the app worked out: a table value is read again from the table on the way in,
// so a reading that changes when a page is re-read cannot come back stale out
// of an old project file.

import 'dart:convert';

/// The module name in the project file.
const String kClimateModule = 'climate';

/// The one key the place is stored under.
const String kClimateInputKey = 'input';

class ClimateInput {
  const ClimateInput({
    this.governorate,
    this.windSite,
    this.seismicPlace,
    this.vManual,
    this.agManual,
    this.temperatureC,
  });

  /// The governorate as table (8-2-b) prints it.
  final String? governorate;

  /// The row of table (7-1) the wind speed is read from, by the enum's name.
  /// Stored because a governorate can hold four rows and the table does not say
  /// which one is the site; the engineer does.
  final String? windSite;

  /// The city the seismic row is for, where table (8-2-b) prints more than one
  /// row for the governorate.
  final String? seismicPlace;

  /// A basic wind speed the engineer entered instead of the table's, m/s.
  final double? vManual;

  /// A design ground acceleration he entered instead of the table's, in g.
  final double? agManual;

  /// The design temperature range he entered, K. No page read in this
  /// repository prints one against a place, so it is entered and not read.
  final double? temperatureC;
}

String encodeClimateInput(ClimateInput i) => jsonEncode({
  'governorate': i.governorate,
  'windSite': i.windSite,
  'seismicPlace': i.seismicPlace,
  'vManual': i.vManual,
  'agManual': i.agManual,
  'temperature': i.temperatureC,
});

double? _d(Object? v) => v is num ? v.toDouble() : null;
String? _s(Object? v) => v is String && v.isNotEmpty ? v : null;

ClimateInput? decodeClimateInput(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final m = Map<String, dynamic>.from(decoded);
    return ClimateInput(
      governorate: _s(m['governorate']),
      windSite: _s(m['windSite']),
      seismicPlace: _s(m['seismicPlace']),
      vManual: _d(m['vManual']),
      agManual: _d(m['agManual']),
      temperatureC: _d(m['temperature']),
    );
  } catch (_) {
    return null;
  }
}
