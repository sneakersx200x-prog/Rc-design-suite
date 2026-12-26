import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/panelled_beams.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/portal_frame_engine.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/ribbed_slab.dart';
import 'package:astruct/seismic_engine.dart' show DuctilityLevel;
import 'package:astruct/slab_engine.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/verification/element_checks.dart';
import 'package:astruct/verification/site_tests.dart';
import 'package:astruct/verification/verification_check.dart';
import 'package:astruct/wall_engine.dart';

import 'pile_cap_fixture.dart';

/// A hollow-block panel, ribbed or waffle, on one set of numbers: the two
/// kinds are one engine and one set of rows, so the audit walks both.
RibbedPanelDesign _panel(RibbedKind kind) => ribbedPanelDesign(
  dimensions: RibbedDimensions(
    kind: kind,
    ribSpacingMm: 500,
    ribWidthMm: 120,
    toppingMm: 70,
    depthMm: 300,
  ),
  shortSpanM: 5,
  longSpanM: 7,
  wuKnm2: 12,
  liveLoadKnm2: 3,
  flangeComplete: true,
  toppingMm: 70,
  coverMm: 25,
  barMm: 12,
  fcu: 30,
  fy: 400,
  oneWay: false,
);

/// One direction of a panelled (two-way ribbed) floor.
PanelledBeamDesign? _panelled(double share) => panelledBeamFor(
  wAverageKnm2: 12,
  share: share,
  spacingM: 5.0,
  spanM: 5.0,
  otherSpacingM: 6.0,
  slabThicknessMm: 150,
  beamWidthMm: 250,
  beamDepthMm: 600,
  coverMm: 40,
  barMm: 16,
  fcu: 30,
  fy: 420,
);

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
      // The list is empty because every chapter-8 clause has been read and now
      // stands as a row of its own. It stays in the code so the next unread
      // clause has somewhere to go, and this test keeps that honest: a clause
      // added back here must name its page, its number and its title in both
      // languages, and the row it becomes must not be invented from the title.
      for (final c in kChapter8Pending) {
        expect(c.source.reference, isNotEmpty);
        expect(c.source.page, isNotEmpty, reason: c.source.reference);
        expect(c.titleAr.trim(), isNotEmpty);
        expect(c.titleEn.trim(), isNotEmpty);
      }
    });

    test('the clauses that were pending are rows now, each with its page', () {
      // Read off the print and converted one by one. A clause read and then
      // dropped, or a row whose clause number drifted, shows up here rather
      // than as a gap on the tab.
      const read = ['8-11', '8-12', '8-13', '8-14', '8-15', '8-16', '8-17'];
      final carried = kSiteTests
          .map((t) => t.source.reference)
          .where((r) => read.contains(r))
          .toSet();
      expect(carried, read.toSet());
      for (final t in kSiteTests.where((t) => read.contains(t.source.reference))) {
        expect(t.source.page.trim(), isNotEmpty, reason: t.id);
        expect(t.conditionAr.trim(), isNotEmpty, reason: t.id);
        expect(t.conditionEn.trim(), isNotEmpty, reason: t.id);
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

  group('the rows against their own numbers', () {
    // One fixture per element family, all of them real designs from the real
    // engines: an audit that walks a hand-made check would pass while the
    // engine's own numbers disagreed. Every element the app has a module for
    // is in this list, so the next element added without a fixture shows up as
    // a missing sheet rather than as a silent gap.
    final sheets = <String, ElementVerification>{
      'beams': beamVerification(
        designBeamLine(
          ContinuousBeam([const BeamSpan(lengthM: 6.0, wKnm: 25.0)]).solve(),
          const BeamDesignInputs(fcu: 30, fy: 420),
        ),
      ),
      'footings': footingVerification(sampleFootings().results.first),
      'walls': wallVerification(
        designWall(
          const WallInput(
            id: 'W1',
            t: 200,
            length: 3000,
            height: 3000,
            lf: 3000,
            bracing: 1,
            rhoPct: 0.6,
            puKn: 800,
            m2Knm: 120,
            m1Knm: 60,
            k: 0.8,
          ),
          const WallConfig(
            fcu: 30,
            fy: 400,
            fcd: 15,
            dc: 16,
            dcs: 8,
            ka: 0.8,
            cbd: 0.85,
            cover: 25,
          ),
        ),
      ),
      'stairs': () {
        const base = StairInput(fy: 400, fcu: 25, coverMm: 20);
        const space = StairSpaceInput();
        return stairVerification(
          StairEngine.run(base),
          StairDetailer.detail(
            spaceInput: space,
            base: base,
            space: StairSpaceSolver.solve(space),
          ),
        );
      }(),
      'pile_caps': pileCapVerification(designPileCap(samplePileCapInput())!),
      'combined_footings': combinedFootingVerification(
        CombinedFootingDesign.tryFrom(
          const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
        )!,
      ),
      'ribbed': ribbedVerification(_panel(RibbedKind.ribbed)),
      'waffle': ribbedVerification(_panel(RibbedKind.waffle)),
      'slabs': slabVerification(
        const SlabInputs(
          fcu: 30,
          fy: 420,
          cover: 20,
          barDiameter: 12,
          thickness: 160,
        ),
      ),
    };

    // The column groups and the screens that are not a member.
    final workbook = workbookDesign(const ColumnsConfig(fcu: 30, fy: 420));
    for (final g in workbook.groups.where((g) => g.active).take(3)) {
      sheets['columns/${g.code}'] = columnVerification(
        g,
        lambdaLimit: workbook.config.lambdaLimit,
      );
    }
    sheets['punching'] = punchingVerification(
      designPunching(
        const PunchInput(
          columnType: 1,
          aMm: 400,
          bMm: 400,
          dMm: 200,
          qupKn: 600,
          qKn: 500,
          momentKnm: 60,
        ),
        const PunchConfig(fcu: 30),
      ),
    );
    sheets['portal_frame'] = frameVerification(
      designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          fy: 420,
          ductility: DuctilityLevel.adequate,
        ),
      ),
    );
    final shares = panelledShares(longSpanM: 6.0, shortSpanM: 5.0)!;
    sheets['panelled'] = panelledVerification(
      _panelled(shares.alpha),
      _panelled(shares.alpha),
    );

    test('every element family is walked by this audit', () {
      // A fixture list that quietly loses an element is how an element goes
      // unaudited. These are the ids the module list carries.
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
        'punching',
        'portal_frame',
      ];
      for (final id in ids) {
        expect(
          sheets.keys.any((k) => k == id || k.startsWith('$id/')),
          isTrue,
          reason: '$id has no fixture in the audit',
        );
      }
    });

    test('every row that holds two numbers agrees with its verdict', () {
      // A row whose word disagrees with its figures is worse than no row: the
      // word is what a reader believes. This walks real designs, not fixtures.
      for (final entry in sheets.entries) {
        for (final c in entry.value.checks) {
          final agree = c.numbersAgree;
          if (agree == null) continue;
          expect(
            agree,
            isTrue,
            reason:
                '${entry.key}/${c.id}: provided ${c.value} against required '
                '${c.limit} reads ${c.verdict.label()}',
          );
        }
      }
    });

    test('the shrinkage row reports the clause\'s greater limb', () {
      // 6-7-1 item 3 asks for two limbs and the greater of them: 0.10 % of the
      // concrete section on a one-metre strip at the footing thickness, and not
      // less than 20 % of the main steel. The row must carry the clause's
      // greater figure, not whatever the engine happens to hold, and it must
      // say where the per-metre unit comes from, because item 3 does not print
      // it.
      final footing = sheets['footings']!;
      final row = footing.checks.firstWhere((c) => c.id == 'shrinkage_steel');
      final design = sampleFootings().results.first;
      final percent = 0.20 * design.asMainProvidedMm2;
      final strip = 0.0010 * 1000 * design.thicknessMm;
      expect(
        row.requiredNumber,
        closeTo(percent > strip ? percent : strip, 0.5),
        reason: 'the limit is not the greater of the clause\'s two limbs',
      );
      expect(
        row.noteAr.contains('في المتر'),
        isTrue,
        reason:
            'the Arabic note does not say where the per-metre unit comes from',
      );
      expect(
        row.noteEn.contains('per metre'),
        isTrue,
        reason:
            'the English note does not say where the per-metre unit comes from',
      );
      // And the word agrees with the two numbers, like every other row.
      expect(row.numbersAgree, anyOf(isNull, isTrue));
    });

    test('a clause read only as far as its heading says what is missing', () {
      // A row that admits its clause was not read and stops there tells a
      // reader to trust nothing on the element. Each of those rows has to name
      // the part of the clause that is missing and what it will check once that
      // part is read - and the sentence has to be on the row, not in a map
      // nobody draws.
      expect(kReadingGaps, isNotEmpty);
      for (final key in kReadingGaps.keys) {
        final parts = key.split('/');
        final sheet = sheets.entries
            .firstWhere(
              (e) => e.key == parts[0] || e.key.startsWith('${parts[0]}/'),
            )
            .value;
        final row = sheet.checks.where((c) => c.id == parts[1]).toList();
        expect(row, hasLength(1), reason: '$key is not a row on its element');
        expect(
          row.first.noteAr.contains('الناقص'),
          isTrue,
          reason: '$key: the Arabic note does not name what is missing',
        );
        expect(
          row.first.noteEn.contains('Missing'),
          isTrue,
          reason: '$key: the English note does not name what is missing',
        );
      }
    });

    test('a pass or a fail carries the two numbers it compared', () {
      // The verdict word is a claim that a comparison was made. A row that says
      // PASS with an empty value or an empty limit is a comparison the reader
      // cannot see, and it is indistinguishable from a row that passed because
      // nothing was computed. Every other state - not computed, review, the
      // code silent, not checked, not applicable - may hold a sentence instead,
      // because that is what those states mean.
      for (final entry in sheets.entries) {
        for (final c in entry.value.checks) {
          if (c.verdict != CheckVerdict.pass &&
              c.verdict != CheckVerdict.fail) {
            continue;
          }
          if (c.qualitative) {
            // A comparison in words: a band, or a condition on a stated input.
            // Both cells are still filled, because an empty cell is the thing
            // this test exists to stop.
            expect(
              c.value.trim(),
              isNotEmpty,
              reason: '${entry.key}/${c.id}: qualitative with no value',
            );
            expect(
              c.limit.trim(),
              isNotEmpty,
              reason: '${entry.key}/${c.id}: qualitative with no limit',
            );
            continue;
          }
          expect(
            c.providedNumber,
            isNotNull,
            reason: '${entry.key}/${c.id}: ${c.verdict.label()} with no value',
          );
          expect(
            c.requiredNumber,
            isNotNull,
            reason: '${entry.key}/${c.id}: ${c.verdict.label()} with no limit',
          );
        }
      }
    });
  });

  group('the elements', () {
    test(
      'every element gets the rows its own scope carries, and no others',
      () {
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
          'punching',
          'portal_frame',
        ];
        final expected = kSiteTests
            .where((t) => t.scope != SiteScope.precast)
            .map((t) => t.id)
            .toSet();
        for (final id in ids) {
          final got = siteTestsFor(id).map((t) => t.id).toSet();
          expect(got, expected, reason: id);
        }
      },
    );

    test('an element with no profile borrows nothing', () {
      // A list borrowed from another element reads as this element's own
      // requirements, which is worse than an empty list.
      expect(siteTestsFor('no_such_element'), isEmpty);
    });

    test('the precast steam cycle is on no element tab', () {
      const ids = ['slabs', 'beams', 'columns', 'footings', 'walls', 'stairs'];
      for (final id in ids) {
        expect(
          siteTestsFor(id).any((t) => t.scope == SiteScope.precast),
          isFalse,
          reason: id,
        );
      }
    });
  });
}
