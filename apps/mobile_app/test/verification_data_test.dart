import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/verification/element_checks.dart';
import 'package:astruct/verification/site_tests.dart';

// The verification tab's rows are data, and data drifts. These hold the two
// things a reader depends on and a diff cannot show: that no row is missing a
// clause or a page, and that no two rows answer to the same id - because the
// same id twice is how one check quietly becomes two, or one of them stops
// being the one the screen reads.
void main() {
  group('the site tests', () {
    test('every row carries a clause and a page', () {
      expect(kSiteTests, isNotEmpty);
      for (final t in kSiteTests) {
        expect(t.source.isPrintedCode, isTrue, reason: t.id);
        expect(t.source.reference, isNotEmpty, reason: t.id);
        expect(t.source.page, isNotEmpty, reason: t.id);
      }
    });

    test('every row is in both languages, and names a stage', () {
      for (final t in kSiteTests) {
        expect(t.nameAr.trim(), isNotEmpty, reason: t.id);
        expect(t.nameEn.trim(), isNotEmpty, reason: t.id);
        expect(t.conditionAr.trim(), isNotEmpty, reason: t.id);
        expect(t.conditionEn.trim(), isNotEmpty, reason: t.id);
        expect(t.stageAr.trim(), isNotEmpty, reason: t.id);
        expect(t.stageEn.trim(), isNotEmpty, reason: t.id);
      }
    });

    test('the ids are unique', () {
      final ids = kSiteTests.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('no test is carried from the prestressed appendix', () {
      // The appendix prints its own sampling frequency (one sample per 100 m3)
      // and it belongs to prestressed works. A row citing it here would be a
      // real page behind the wrong element.
      for (final t in kSiteTests) {
        expect(t.source.reference.contains('م-٢'), isFalse, reason: t.id);
      }
    });
  });

  group('the unread chapter-8 list', () {
    test('every clause is named with its page', () {
      expect(kChapter8Pending, isNotEmpty);
      for (final c in kChapter8Pending) {
        expect(c.source.reference, isNotEmpty);
        expect(c.source.page, isNotEmpty, reason: c.source.reference);
        expect(c.titleAr.trim(), isNotEmpty);
        expect(c.titleEn.trim(), isNotEmpty);
      }
    });

    test('8-13 is not in it: it was read on p.8-17', () {
      expect(
        kChapter8Pending.any((c) => c.source.reference == '8-13'),
        isFalse,
      );
    });
  });

  group('the pile cap clause list', () {
    test('every id in the table is an id the engine sets, and the reverse', () {
      // The table is keyed by the check's own id, so a reorder cannot hide. What
      // can still hide is a key that was renamed on one side: the table would
      // keep a clause nobody looks up, and a check would find nothing. Reading
      // the engine's own keys is how that shows up here instead of on a screen.
      final engine = File('lib/pile_cap_engine.dart').readAsStringSync();
      final set = RegExp(r"key: '([a-z_]+)'")
          .allMatches(engine)
          .map((m) => m.group(1)!)
          .toSet();
      expect(set, isNotEmpty);
      expect(set, kPileCapCheckSources.keys.toSet());
    });

    test('every clause names its page, inside the clause string', () {
      // A bare page number in a field of its own is read by the citation
      // checker as a clause number.
      for (final e in kPileCapCheckSources.entries) {
        expect(e.value.clause, isNotEmpty, reason: e.key);
        expect(e.value.clause.contains('p.'), isTrue, reason: e.key);
      }
    });
  });

  group('the elements', () {
    test('every element gets the same site rows', () {
      const ids = [
        'slabs',
        'beams',
        'columns',
        'footings',
        'walls',
        'stairs',
        'pile_caps',
        'combined_footings',
        'ribbed',
        'waffle',
        'panelled',
      ];
      for (final id in ids) {
        expect(siteTestsFor(id).length, kSiteTests.length, reason: id);
      }
    });
  });
}
