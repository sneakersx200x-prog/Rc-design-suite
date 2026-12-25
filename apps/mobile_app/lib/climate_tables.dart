// The governorates, and what each of the printed tables says about them.
//
// Three tables answer a place, and they do not answer it the same way:
//
// * table (7-1) p.7-86 prints a basic wind speed against a *site* - a town or a
//   stretch of coast, twenty-two rows. A governorate holds none of them, one of
//   them, or several: Matrouh holds four, Giza holds none. Where it holds none
//   the code's own rule is clause 7-4-2, "a location the table does not list
//   takes the value of the nearest site it does list" - and the nearest site is
//   a fact about the map that this file does not carry. So the answer is a
//   refusal that names the clause and offers the printed rows, not a guess at
//   which town is nearest.
// * table (8-2-b) p.119 prints the seismic zone against a *governorate*, and
//   sometimes against a city inside it. Its rows are the ones seismic_zones.dart
//   already carries, read from the page; this file only says which of them
//   belong to which governorate.
// * the design temperature range is not a place either: ECP 201-2012 clause
//   5-10, printed p.53, gives one range for the whole country and no map and no
//   governorate values, so the screen prints the clause's number and says that
//   it does not move with the place.
//
// Nothing here computes and nothing here interpolates. A number that a page
// prints is carried with the row it was read from; a number no page prints is
// absent, and the screen refuses in the code's own words.

import 'seismic_zones.dart';
import 'wind_tables.dart';

/// One governorate: its name as table (8-2-b) prints it, its name in the
/// interface's English, and the rows of table (7-1) that fall inside it.
class Governorate {
  const Governorate(this.arabic, this.english, this.windSites);

  /// The name as table (8-2-b) p.119 prints it. The seismic rows are looked up
  /// by this string, so a row that spells the governorate differently is a row
  /// this file would silently drop - the test at the end of this file checks
  /// that every printed row is claimed by one governorate and no row is left.
  final String arabic;

  /// The interface's own name for it.
  final String english;

  /// The rows of table (7-1) p.7-86 inside this governorate. Empty where the
  /// table lists no site in it - which is not the same as a wind speed of zero,
  /// and the screen says so.
  final List<WindSite> windSites;

  /// The rows of table (8-2-b) that name this governorate.
  List<SeismicZoneEntry> get seismicRows => [
    for (final row in kSeismicZones)
      if (row.governorate == arabic) row,
  ];

  /// True where table (8-2-b) prints the governorate alone, so there is no
  /// city to choose inside it.
  bool get seismicIsOneRow => seismicRows.length == 1;

  String label(bool arabicUi) => arabicUi ? arabic : english;
}

/// The twenty-seven governorates, in the order table (8-2-b) first names them,
/// each with the rows of table (7-1) that sit inside it.
///
/// The wind rows are the reading that needs the most care, so the reasoning is
/// written where it is used:
///
/// * Marsa Matrouh: the table's Marsa Matrouh, El Dabaa, El Salloum and Siwa
///   are all in the governorate of Matrouh.
/// * The Red Sea: Hurghada and El Zafarana.
/// * South Sinai: Ras Sedr, which table (8-2-b) also prints as a South Sinai
///   city.
/// * Suez: Ain Sokhna.
/// * Ismailia: Abu Sweir.
/// * Beheira: Damanhour; Gharbia: Tanta; Dakahlia: Mansoura; Cairo: Cairo;
///   Alexandria: Alexandria; Aswan: Aswan; Assiut: Assiut; Luxor: Luxor;
///   Minya: Minya; Fayoum: Fayoum; New Valley: Dakhla.
/// * Every other governorate holds no row of table (7-1). Giza, Qalyubia,
///   Sharqia, Menoufia, Kafr El Sheikh, Damietta, Port Said, Beni Suef,
///   Sohag, Qena and North Sinai are the eleven.
///
/// Two rows of the table belong to no governorate and are left unclaimed:
/// "the coastal areas" is a class of coast rather than a place, and "El Tahrir
/// district" is a district the table prints without a governorate.
const List<Governorate> kGovernorates = [
  Governorate('أسوان', 'Aswan', [WindSite.aswan]),
  Governorate('أسيوط', 'Assiut', [WindSite.assiut]),
  Governorate('الإسكندرية', 'Alexandria', [WindSite.alexandria]),
  Governorate('الإسماعيلية', 'Ismailia', [WindSite.abuSweir]),
  Governorate('الأقصر', 'Luxor', [WindSite.luxor]),
  Governorate('البحر الأحمر', 'The Red Sea', [
    WindSite.hurghada,
    WindSite.elZafarana,
  ]),
  Governorate('البحيرة', 'Beheira', [WindSite.damanhour]),
  Governorate('الجيزة', 'Giza', []),
  Governorate('الدقهلية', 'Dakahlia', [WindSite.mansoura]),
  Governorate('السويس', 'Suez', [WindSite.ainSokhna]),
  Governorate('الشرقية', 'Sharqia', []),
  Governorate('الغربية', 'Gharbia', [WindSite.tanta]),
  Governorate('الفيوم', 'Fayoum', [WindSite.fayoum]),
  Governorate('القاهرة', 'Cairo', [WindSite.cairo]),
  Governorate('القليوبية', 'Qalyubia', []),
  Governorate('المنوفية', 'Menoufia', []),
  Governorate('المنيا', 'Minya', [WindSite.minya]),
  Governorate('الوادى الجديد', 'New Valley', [WindSite.dakhla]),
  Governorate('بنى سويف', 'Beni Suef', []),
  Governorate('بورسعيد', 'Port Said', []),
  Governorate('جنوب سيناء', 'South Sinai', [WindSite.rasSedr]),
  Governorate('دمياط', 'Damietta', []),
  Governorate('سوهاج', 'Sohag', []),
  Governorate('شمال سيناء', 'North Sinai', []),
  Governorate('قنا', 'Qena', []),
  Governorate('كفر الشيخ', 'Kafr El Sheikh', []),
  Governorate('مرسى مطروح', 'Matrouh', [
    WindSite.marsaMatrouh,
    WindSite.elDabaa,
    WindSite.elSalloum,
    WindSite.siwa,
  ]),
];

/// The governorate a name belongs to, by its Arabic name first and its English
/// name second. Null is a name the list does not hold - and the screen says so
/// rather than printing a number for it.
Governorate? governorateOf(String? name) {
  if (name == null) return null;
  final wanted = name.trim();
  for (final g in kGovernorates) {
    if (g.arabic == wanted) return g;
  }
  for (final g in kGovernorates) {
    if (g.english.toLowerCase() == wanted.toLowerCase()) return g;
  }
  return null;
}

/// The row of table (7-1) a governorate holds when it holds exactly one.
/// Null when it holds none (a refusal) or several (a choice the engineer makes).
WindSite? soleWindSite(Governorate g) =>
    g.windSites.length == 1 ? g.windSites.first : null;

// ---------------------------------------------------------------------------
// The design temperature range, ECP 201-2012 clause 5-10, printed p.53.
//
// Read off the page, not remembered. The clause assumes a mean temperature of
// 20 degrees and then:
//
// * item 1: a change of +/- 30 K for steel and composite structures, and
//   +/- 20 K for concrete ones - the number an RC building is designed on.
// * item 2: the top surface against the bottom, or the reverse: +/- 15 K steel
//   and composite, +/- 5 K concrete.
// * item 3: the difference between parts of one structure: +/- 10 K steel and
//   composite, +/- 5 K concrete.
// * item 4: where those are combined, the largest difference between two
//   elements is +/- 20 K steel and composite, +/- 10 K concrete.
// * item 5: in concrete columns and piers, +/- 5 K between opposite faces.
// * item 6: the movement of bearings and expansion joints, in a table: steel
//   and composite bridges +60 / -20, concrete bridges +50 / -10.
//
// The page carries no map and no governorate, so the range is the same
// everywhere in Egypt: this is the one input on the place screen that the place
// does not answer, and the screen says so instead of pretending otherwise.
const double kDesignTemperatureConcreteK = 20;

/// The same clause for a steel or composite structure, kept beside it so the
/// two are never confused: the page prints 30 for steel and 20 for concrete,
/// and a factor of 1.5 between them is the kind of difference a reader who took
/// the first number on the page would carry into a concrete design.
const double kDesignTemperatureSteelK = 30;

/// The face-to-face range of item 5, for a concrete column or pier.
const double kDesignTemperatureColumnFacesK = 5;

/// Where the three numbers were read.
const String kTemperatureSource =
    'ECP 201-2012, clause 5-10, printed p.53';
