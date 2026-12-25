// The guards on the two tables the place page reads.
//
// The wind table is a printed page with five rows and twenty-two places in it,
// and the twenty-two places are the whole of what it says about Egypt. A list
// that loses one is a list that answers "not in the table" for a place the code
// prints, which is exactly the wrong way for this to fail: quiet, plausible and
// wrong. So the count, the five speeds and every printed place are asserted
// here, and the eleven governorates the table genuinely does not name are named
// too - not because they are missing from the transcription, but because the
// page does not print them and clause 7-4-2 is what covers them.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/climate_tables.dart';
import 'package:astruct/seismic_zones.dart';
import 'package:astruct/wind_tables.dart';

void main() {
  test('table (7-1) p.86 prints five speeds and twenty-two places', () {
    // The page, read row by row: 42, 39, 36, 33, 30.
    final printed = {
      42.0: [
        WindSite.marsaMatrouh,
        WindSite.elDabaa,
        WindSite.elZafarana,
      ],
      39.0: [WindSite.elSalloum, WindSite.rasSedr, WindSite.ainSokhna],
      36.0: [
        WindSite.aswan,
        WindSite.assiut,
        WindSite.hurghada,
        WindSite.abuSweir,
        WindSite.alexandria,
        WindSite.coastalAreas,
      ],
      33.0: [
        WindSite.cairo,
        WindSite.dakhla,
        WindSite.siwa,
        WindSite.luxor,
      ],
      30.0: [
        WindSite.minya,
        WindSite.fayoum,
        WindSite.tanta,
        WindSite.tahrir,
        WindSite.damanhour,
        WindSite.mansoura,
      ],
    };

    final counted = <WindSite, double>{};
    for (final entry in printed.entries) {
      for (final site in entry.value) {
        counted[site] = entry.key;
      }
    }

    expect(
      WindSite.values.length,
      22,
      reason: 'the printed table changed; re-read page 86 before updating this '
          'test - it prints five speeds and twenty-two places',
    );
    for (final site in WindSite.values) {
      expect(
        counted.containsKey(site),
        isTrue,
        reason: '${site.name} is in the app and not on the page',
      );
      expect(
        site.speedMps,
        counted[site],
        reason: '${site.name} reads ${site.speedMps} and the page prints '
            '${counted[site]}',
      );
    }
  });

  test('the twenty-seven governorates are all named, and the eleven the wind '
      'table does not print are the eleven this list says', () {
    expect(kGovernorates.length, 27);

    final named = {
      for (final g in kGovernorates)
        if (g.windSites.isNotEmpty) g.arabic,
    };
    // Table (7-1) prints places, not governorates: eleven of the twenty-seven
    // hold none of its twenty-two rows. Clause 7-4-2 is what covers them, and
    // the screen refuses rather than guessing which printed town is nearest.
    const absent = {
      'الجيزة',
      'القليوبية',
      'الشرقية',
      'المنوفية',
      'كفر الشيخ',
      'دمياط',
      'بورسعيد',
      'بنى سويف',
      'سوهاج',
      'قنا',
      'شمال سيناء',
    };
    expect(named.length, 27 - absent.length);
    for (final g in kGovernorates) {
      if (absent.contains(g.arabic)) {
        expect(
          g.windSites,
          isEmpty,
          reason: '${g.arabic} is on the absent list and holds a row',
        );
      } else {
        expect(
          g.windSites,
          isNotEmpty,
          reason: '${g.arabic} holds no row and is not on the absent list - the '
              'printed table changed; re-read page 86 before updating this test',
        );
      }
    }
  });

  test('every governorate the seismic table prints is claimed by the list', () {
    final claimed = {for (final g in kGovernorates) g.arabic};
    for (final row in kSeismicZones) {
      expect(
        claimed.contains(row.governorate),
        isTrue,
        reason: 'table (8-2-b) prints ${row.governorate} and the list has no '
            'governorate of that name',
      );
    }
  });
}
