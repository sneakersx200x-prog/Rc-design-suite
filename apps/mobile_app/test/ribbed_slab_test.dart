import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';
import 'package:astruct/slab_ribbed_two_way_tables.dart';

RibbedDimensions _dims({
  RibbedKind kind = RibbedKind.ribbed,
  double e = 600,
  double b = 120,
  double ts = 70,
  double t = 300,
}) => RibbedDimensions(
  kind: kind,
  ribSpacingMm: e,
  ribWidthMm: b,
  toppingMm: ts,
  depthMm: t,
);

void _momentsAndRibs() {
  group('the two-way moments come from the table the flange gives', () {
    test('light live load on a complete flange: table 6-2-a, sum below 1', () {
      final m = ribbedTwoWayMoments(
        shortSpanM: 5,
        longSpanM: 7,
        wuKnm2: 12,
        liveLoadKnm2: 3,
        flangeComplete: true,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      expect(m.basis, 'Table 6-2-a, p.6-9');
      expect(m.factor, closeTo(1 / 8, 1e-12));
      expect(m.momentClause, 'Eq 6-4-a p.6-5');
      expect(m.sum, lessThan(1.0));
      expect(m.mShortKNmPerM, closeTo(m.alpha * (1 / 8) * 12 * 25, 1e-9));
      expect(m.mLongKNmPerM, closeTo(m.beta * (1 / 8) * 12 * 49, 1e-9));
    });

    test('incomplete flange: table 6-2-b, and it carries more', () {
      final complete = ribbedTwoWayMoments(
        shortSpanM: 5,
        longSpanM: 7,
        wuKnm2: 12,
        liveLoadKnm2: 3,
        flangeComplete: true,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      final incomplete = ribbedTwoWayMoments(
        shortSpanM: 5,
        longSpanM: 7,
        wuKnm2: 12,
        liveLoadKnm2: 3,
        flangeComplete: false,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      expect(incomplete.basis, 'Table 6-2-b, p.6-15');
      expect(incomplete.mShortKNmPerM, greaterThan(complete.mShortKNmPerM));
    });

    test('no printed table means no moment, not a borrowed one', () {
      expect(
        ribbedTwoWayMoments(
          shortSpanM: 5,
          longSpanM: 7,
          wuKnm2: 12,
          liveLoadKnm2: 6,
          flangeComplete: true,
          momentCase: SlabMomentCase.simplySupported,
        ),
        isNull,
      );
    });

    test('a ratio outside 1.0 to 2.0 is refused', () {
      expect(
        ribbedTwoWayMoments(
          shortSpanM: 4,
          longSpanM: 10,
          wuKnm2: 12,
          liveLoadKnm2: 3,
          flangeComplete: false,
          momentCase: SlabMomentCase.simplySupported,
        ),
        isNull,
      );
    });
  });

  group('the transverse ribs of 6-2-2-2', () {
    test('light live load: one rib, and the clause line travels', () {
      final t = transverseRibsFor(liveLoadKnm2: 2.0, spanM: 9);
      expect(t.count, 1);
      // The clause prints its spans in metres («٥٫٠٠ م», «٤٫٠٠ م و٧٫٠٠ م»), so
      // the count is the code's own sentence. This used to carry a caveat
      // calling it an inference from a millimetre print; that caveat was wrong
      // and is gone, and what travels now is the clause and its pages.
      expect(t.basis, startsWith('CODE |'));
      expect(t.basis, contains('6-2-2-2'));
      expect(t.basis, contains('6-14'));
      expect(t.basis, isNot(contains('inference')));
    });

    test('heavy live load: one rib to 7 m, three above it', () {
      expect(transverseRibsFor(liveLoadKnm2: 4.0, spanM: 6.0).count, 1);
      expect(transverseRibsFor(liveLoadKnm2: 4.0, spanM: 8.0).count, 3);
    });
  });
}

void _ribSteel() {
  group('the steel of one rib', () {
    test('a rib carries the moment per metre over its own spacing', () {
      final st = ribSteelFor(
        momentKNmPerM: 20,
        ribSpacingM: 0.6,
        ribWidthMm: 120,
        depthMm: 300,
        coverMm: 25,
        stirrupMm: 8,
        barMm: 12,
        fcu: 30,
        fy: 400,
      )!;
      expect(st.momentPerRibKNm, closeTo(12.0, 1e-9));
      // t - cover - phi_link - phi_bar/2: 300 - 25 - 8 - 6 = 261. The link
      // was left out before this, which made d 269 and the steel 3.5 per
      // cent light - an error in the unsafe direction.
      expect(st.effectiveDepthMm, closeTo(300 - 25 - 8 - 6, 1e-9));
      expect(st.overStressed, isFalse);
      expect(st.asRequiredMm2, greaterThan(0));
    });

    test('a small moment is governed by the minimum, not by flexure', () {
      final st = ribSteelFor(
        momentKNmPerM: 1,
        ribSpacingM: 0.6,
        ribWidthMm: 120,
        depthMm: 300,
        coverMm: 25,
        stirrupMm: 8,
        barMm: 12,
        fcu: 30,
        fy: 400,
      )!;
      expect(st.governedByMinimum, isTrue);
      expect(st.asRequiredMm2, closeTo(st.asMinMm2, 1e-9));
    });

    test('wider spacing means more steel in the rib', () {
      RibSteel? at(double spacing) => ribSteelFor(
        momentKNmPerM: 20,
        ribSpacingM: spacing,
        ribWidthMm: 120,
        depthMm: 300,
        coverMm: 25,
        stirrupMm: 8,
        barMm: 12,
        fcu: 30,
        fy: 400,
      );
      expect(at(0.7)!.asRequiredMm2, greaterThan(at(0.5)!.asRequiredMm2));
    });

    test('a section that is not described returns null, not a number', () {
      expect(
        ribSteelFor(
          momentKNmPerM: 20,
          ribSpacingM: 0,
          ribWidthMm: 120,
          depthMm: 300,
          coverMm: 25,
        stirrupMm: 8,
          barMm: 12,
          fcu: 30,
          fy: 400,
        ),
        isNull,
      );
    });
  });
}

void _momentCases() {
  group('the moment cases are a closed table, not a free denominator', () {
    test('each case carries its coefficient and its clause', () {
      final ss = slabMomentFactorFor(SlabMomentCase.simplySupported);
      expect(ss.factor, closeTo(1 / 8, 1e-12));
      expect(ss.isHogging, isFalse);
      final cont = slabMomentFactorFor(SlabMomentCase.continuousSupportHogging);
      expect(cont.factor, closeTo(-1 / 16, 1e-12));
      expect(cont.isHogging, isTrue);
      expect(cont.clause, 'Eq 6-2 p.6-5');
      final partial = slabMomentFactorFor(
        SlabMomentCase.partiallyFixedEndHogging,
      );
      expect(partial.factor, closeTo(-1 / 24, 1e-12));
      final minPos = slabMomentFactorFor(
        SlabMomentCase.continuousSaggingMinimum,
      );
      expect(minPos.factor, closeTo(1 / 16, 1e-12));
    });

    test(
      'a hogging case gives a negative moment and a sagging one positive',
      () {
        final hog = ribbedTwoWayMoments(
          shortSpanM: 5,
          longSpanM: 7,
          wuKnm2: 12,
          liveLoadKnm2: 3,
          flangeComplete: false,
          momentCase: SlabMomentCase.continuousSupportHogging,
        )!;
        expect(hog.mShortKNmPerM, lessThan(0));
        final sag = ribbedTwoWayMoments(
          shortSpanM: 5,
          longSpanM: 7,
          wuKnm2: 12,
          liveLoadKnm2: 3,
          flangeComplete: false,
          momentCase: SlabMomentCase.simplySupported,
        )!;
        expect(sag.mShortKNmPerM, greaterThan(0));
      },
    );
  });

  group('the effective span of 6-2-1-1-1', () {
    test('the slab thickness is added, not the beam width', () {
      final e = effectiveSpanMm(
        clearSpanMm: 5000,
        slabThicknessMm: 140,
        centreToCentreMm: 5400,
      )!;
      expect(e.mm, closeTo(5250, 1e-9));
      expect(e.governedBy, '1.05 times the clear span');
    });

    test('1.05 times the clear span caps it', () {
      final e = effectiveSpanMm(
        clearSpanMm: 5000,
        slabThicknessMm: 400,
        centreToCentreMm: 6000,
      )!;
      expect(e.mm, closeTo(5400, 1e-9));
      expect(e.governedBy, 'clear span plus the slab thickness');
    });

    test('centre to centre is the ceiling', () {
      final e = effectiveSpanMm(
        clearSpanMm: 5000,
        slabThicknessMm: 100,
        centreToCentreMm: 5050,
      )!;
      expect(e.mm, closeTo(5050, 1e-9));
      expect(e.governedBy, 'the centre-to-centre distance');
    });

    test('a span that is not described returns null', () {
      expect(
        effectiveSpanMm(
          clearSpanMm: 0,
          slabThicknessMm: 140,
          centreToCentreMm: 5400,
        ),
        isNull,
      );
    });
  });
}

void _topping() {
  group('the topping between two ribs', () {
    test('the distribution mesh is 3 phi 6 per metre, 84.8 mm2', () {
      final st = toppingSteelFor(
        clearBetweenRibsM: 0.48,
        toppingMm: 70,
        coverMm: 20,
        barMm: 8,
        wuKnm2: 12,
        fcu: 30,
        fy: 400,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      expect(st.distributionMeshMm2PerM, closeTo(84.82, 0.01));
    });

    test('a short clear space is governed by the minimum', () {
      final st = toppingSteelFor(
        clearBetweenRibsM: 0.3,
        toppingMm: 70,
        coverMm: 20,
        barMm: 8,
        wuKnm2: 12,
        fcu: 30,
        fy: 400,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      expect(st.governedByMinimum, isTrue);
    });

    test('a wider clear space asks for more than the minimum', () {
      final st = toppingSteelFor(
        clearBetweenRibsM: 0.7,
        toppingMm: 50,
        coverMm: 20,
        barMm: 8,
        wuKnm2: 30,
        fcu: 30,
        fy: 400,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      expect(st.governedByMinimum, isFalse);
      expect(st.asFlexureMm2PerM, greaterThan(st.asMinMm2PerM));
    });

    test('the clause it does not include is named, not assumed', () {
      final st = toppingSteelFor(
        clearBetweenRibsM: 0.48,
        toppingMm: 70,
        coverMm: 20,
        barMm: 8,
        wuKnm2: 12,
        fcu: 30,
        fy: 400,
        momentCase: SlabMomentCase.simplySupported,
      )!;
      // 24 Dec: the release condition is that no screen prints a clause number
      // the 2025 print does not contain, and 6-1-3-6-10 is one: 6-1 is a single
      // clause with lettered items and has no numbered sub-clauses. The caveat
      // now names the section instead of the number that does not exist.
      expect(st.missing, contains('distribution-steel rule of 6-1'));
    });

    test('a topping that is not described returns null', () {
      expect(
        toppingSteelFor(
          clearBetweenRibsM: 0.48,
          toppingMm: 0,
          coverMm: 20,
          barMm: 8,
          wuKnm2: 12,
          fcu: 30,
          fy: 400,
          momentCase: SlabMomentCase.simplySupported,
        ),
        isNull,
      );
    });
  });
}

void _transverseRib() {
  group('the transverse rib is never lighter than the ribs it ties', () {
    RibSteel main() => ribSteelFor(
      momentKNmPerM: 20,
      ribSpacingM: 0.6,
      ribWidthMm: 120,
      depthMm: 300,
      coverMm: 25,
        stirrupMm: 8,
      barMm: 12,
      fcu: 30,
      fy: 400,
    )!;

    test('bottom steel and section are the main rib own', () {
      final t = transverseRibFor(
        mainRib: main(),
        mainRibWidthMm: 120,
        mainRibDepthMm: 300,
        liveLoadKnm2: 4,
        spanM: 6,
      )!;
      expect(t.bottomSteelMm2, main().asRequiredMm2);
      expect(t.widthMm, 120);
      expect(t.depthMm, 300);
    });

    test('top steel is half the bottom, not less', () {
      final t = transverseRibFor(
        mainRib: main(),
        mainRibWidthMm: 120,
        mainRibDepthMm: 300,
        liveLoadKnm2: 4,
        spanM: 6,
      )!;
      expect(t.topSteelMm2, closeTo(t.bottomSteelMm2 / 2, 1e-9));
    });

    test(
      'the count comes from the live load and the span, with its clause line',
      () {
        final t = transverseRibFor(
          mainRib: main(),
          mainRibWidthMm: 120,
          mainRibDepthMm: 300,
          liveLoadKnm2: 4,
          spanM: 8,
        )!;
        expect(t.count, 3);
        expect(t.caveat, startsWith('CODE |'));
      },
    );
  });
}

void _panel() {
  RibbedPanelDesign panel({
    bool oneWay = false,
    bool flangeComplete = true,
    double live = 3,
  }) => ribbedPanelDesign(
    dimensions: _dims(e: 500, b: 120, ts: 70, t: 300),
    shortSpanM: 5,
    longSpanM: 7,
    wuKnm2: 12,
    liveLoadKnm2: live,
    flangeComplete: flangeComplete,
    toppingMm: 70,
    coverMm: 25,
    barMm: 12,
    fcu: 30,
    fy: 400,
    oneWay: oneWay,
  );

  group('what the sheet must say above the numbers', () {
    test('the caveats carry the missing clause, and no metres inference', () {
      final d = ribbedPanelDesign(
        dimensions: _dims(e: 500, b: 120, ts: 70, t: 300),
        shortSpanM: 5,
        longSpanM: 7,
        wuKnm2: 12,
        liveLoadKnm2: 4,
        flangeComplete: true,
        toppingMm: 70,
        coverMm: 25,
        barMm: 12,
        fcu: 30,
        fy: 400,
        oneWay: false,
      );
      expect(
        d.caveats.any((c) => c.contains('distribution-steel rule of 6-1')),
        isTrue,
      );
      // The metres reading is not a caveat any more: the clause prints its
      // spans in metres, so a warning that it might be millimetres was wrong.
      expect(d.caveats.any((c) => c.contains('inference')), isFalse);
    });

    test(
      'a panel that cannot size its transverse rib refuses and says why',
      () {
        final d = ribbedPanelDesign(
          dimensions: _dims(e: 500, b: 120, ts: 70, t: 300),
          shortSpanM: 5,
          longSpanM: 7,
          wuKnm2: 12,
          liveLoadKnm2: 6,
          flangeComplete: true,
          toppingMm: 70,
          coverMm: 25,
          barMm: 12,
          fcu: 30,
          fy: 400,
          oneWay: false,
        );
        expect(d.refused, isTrue);
        expect(d.refusalReason, contains('table (6-3)'));
        expect(d.transverse, isNull);
      },
    );
  });

  group('the whole panel in one object', () {
    test('a two-way panel is designed, with its branch and its moments', () {
      // The table on p.6-9 is printed (أ-٢-٦), which reads 6-2-a in the
      // print's mirror numbering, and its title covers ribbed slabs with a
      // complete flange. Confirmed on 24 Dec 2026, so this is the default
      // path again.
      final d = panel();
      expect(d.refused, isFalse);
      expect(d.oneWay, isFalse);
      expect(d.branch!.table, RibbedTwoWayTable.completeFlange);
      expect(d.moments!.basis, 'Table 6-2-a, p.6-9');
      expect(d.rib!.asRequiredMm2, greaterThan(0));
      expect(d.topping!.distributionMeshMm2PerM, closeTo(84.82, 0.01));
      expect(d.transverse!.bottomSteelMm2, d.rib!.asRequiredMm2);
    });

    test('a one-way panel reads no alpha and beta at all', () {
      final d = panel(oneWay: true);
      expect(d.oneWay, isTrue);
      expect(d.branch, isNull);
      expect(d.moments, isNull);
      expect(d.refused, isFalse);
      // The rib carries the slab between CENTRES, S = e + b = 500 + 120 = 620
      // mm, not the clear space between them: w L^2/8 per metre times 0.620.
      // This read 0.500 - the clear space - and a rib was designed for a strip
      // of slab narrower than the one it holds.
      expect(d.rib!.momentPerRibKNm, closeTo(12 * 25 / 8 * 0.620, 1e-9));
      expect(d.dimensions.centreSpacingMm, closeTo(620, 1e-9));
      expect(d.dimensions.clearSpaceMm, closeTo(500, 1e-9));
    });

    test('a case with no printed table is refused, with its reason', () {
      final d = panel(flangeComplete: true, live: 6);
      expect(d.refused, isTrue);
      expect(d.refusalReason, contains('table (6-3)'));
    });

    test('a dimension outside the limits is reported, and still designed', () {
      final d = ribbedPanelDesign(
        dimensions: _dims(e: 800, b: 120, ts: 70, t: 300),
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
      expect(d.limitFailures, isNotEmpty);
      expect(d.refused, isFalse);
    });
  });
}

void _sums() {
  group('the sum of a pair, printed and interpolated', () {
    test(
      'table 6-2-b sums to one on a printed row and between two of them',
      () {
        for (final r in [1.4, 1.45, 1.95]) {
          final row = twoWayAlphaBeta(r, flange: CompressionFlange.incomplete)!;
          expect(row.sum, closeTo(1.0, 1e-9), reason: 'r=$r');
        }
      },
    );

    test('table 6-2-a stays below one everywhere, printed or interpolated', () {
      for (final r in [1.0, 1.4, 1.45, 1.75, 2.0]) {
        final row = twoWayAlphaBeta(r, flange: CompressionFlange.complete)!;
        expect(row.sum, lessThan(1.0), reason: 'r=$r');
        expect(row.sum, greaterThan(0.79), reason: 'r=$r');
      }
      final row = twoWayAlphaBeta(1.4, flange: CompressionFlange.complete)!;
      expect(row.alpha, closeTo(0.660, 1e-9));
      expect(row.beta, closeTo(0.172, 1e-9));
      expect(row.sum, closeTo(0.832, 1e-9));
      expect(row.interpolated, isFalse);
    });
  });
}

void main() {
  _momentsAndRibs();
  _sums();
  _panel();
  _transverseRib();
  _topping();
  _momentCases();
  _ribSteel();
  group('the ribbed limits of 6-2-2-1', () {
    test('a panel inside every limit reports nothing', () {
      expect(_dims().failures(), isEmpty);
    });

    test('e above 700 mm is refused, naming the clause and the limit', () {
      // 800 mm also lifts the topping requirement to e/10 = 80, so the spacing
      // is the one asked about here.
      final f = _dims(e: 800)
          .failures()
          .firstWhere((f) => f.what == 'the clear space between ribs');
      expect(f.clause, '6-2-2-1 p.6-14');
      expect(f.what, 'the clear space between ribs');
      expect(f.required, contains('700'));
    });

    test('the rib width is a third of the depth, not a quarter', () {
      expect(
        _dims(b: 99).failures().map((f) => f.what),
        contains('the rib width'),
      );
      expect(_dims(b: 100).failures(), isEmpty);
      expect(
        _dims(b: 190, t: 600).failures().map((f) => f.what),
        contains('the rib width'),
      );
    });

    test('the topping is e/10 or 50, whichever is larger', () {
      expect(
        _dims(e: 600, ts: 55).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(_dims(e: 600, ts: 60).failures(), isEmpty);
      expect(
        _dims(e: 400, ts: 45).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(_dims(e: 400, ts: 50).failures(), isEmpty);
    });
  });

  // Changed on 24 Dec 2026: the waffle clause is printed 6-2-3 on p.6-15
  // (3-2-6), not 6-2-2-5. There is no 6-2-2-5 on the page.
  group('the waffle limits of 6-2-3', () {
    test('the spacing is 1500 mm, not 700', () {
      expect(
        _dims(kind: RibbedKind.waffle, e: 1400, ts: 120).failures(),
        isEmpty,
      );
      expect(
        _dims(
          kind: RibbedKind.waffle,
          e: 1600,
          ts: 140,
        ).failures().map((f) => f.what),
        contains('the spacing between rib centres'),
      );
    });

    test('the rib width is a quarter of the depth, not a third', () {
      expect(
        _dims(kind: RibbedKind.waffle, b: 100, t: 400).failures(),
        isEmpty,
      );
      expect(
        _dims(b: 100, t: 400).failures().map((f) => f.what),
        contains('the rib width'),
      );
    });

    test('the topping is e/12', () {
      expect(
        _dims(
          kind: RibbedKind.waffle,
          e: 1200,
          ts: 99,
        ).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(
        _dims(kind: RibbedKind.waffle, e: 1200, ts: 100).failures(),
        isEmpty,
      );
    });
  });

  group('the branch of 6-2-2-3', () {
    test('incomplete flange: table 6-2-b at any live load', () {
      for (final ll in [2.0, 5.0, 8.0]) {
        final b = ribbedTwoWayBranch(liveLoadKnm2: ll, flangeComplete: false);
        expect(b.table, RibbedTwoWayTable.incompleteFlange, reason: 'll=$ll');
      }
    });

    test('complete flange at or below 5 kN/m2: table 6-2-a', () {
      for (final ll in [2.0, 5.0]) {
        final b = ribbedTwoWayBranch(liveLoadKnm2: ll, flangeComplete: true);
        expect(b.table, RibbedTwoWayTable.completeFlange, reason: 'll=$ll');
      }
    });

    test('complete flange above 5 kN/m2: refused, not sent to 6-2-a', () {
      final b = ribbedTwoWayBranch(liveLoadKnm2: 6.0, flangeComplete: true);
      expect(b.table, isNull);
      expect(b.hasTable, isFalse);
      expect(b.refusal, contains('table (6-3)'));
      expect(
        ribbedTwoWayAlphaBeta(r: 1.4, liveLoadKnm2: 6.0, flangeComplete: true),
        isNull,
      );
    });

    test('the distribution comes from the branch, and the two disagree', () {
      final light = ribbedTwoWayAlphaBeta(
        r: 1.4,
        liveLoadKnm2: 3.0,
        flangeComplete: true,
      )!;
      final incomplete = ribbedTwoWayAlphaBeta(
        r: 1.4,
        liveLoadKnm2: 3.0,
        flangeComplete: false,
      )!;
      expect(light.alpha, closeTo(0.660, 1e-9));
      expect(light.sum, lessThan(1.0));
      expect(incomplete.alpha, closeTo(0.797, 1e-9));
      expect(incomplete.sum, closeTo(1.0, 1e-9));
      expect(incomplete.basis, 'Table 6-2-b, p.6-15');
      expect(light.basis, 'Table 6-2-a, p.6-9');
    });
  });

  group('the transverse rib count is taken on the span the ribs run over', () {
    RibbedPanelDesign panel({required bool oneWay}) => ribbedPanelDesign(
      dimensions: _dims(e: 500, b: 120, ts: 70, t: 300),
      shortSpanM: 5,
      longSpanM: 9,
      wuKnm2: 12,
      liveLoadKnm2: 4,
      flangeComplete: true,
      toppingMm: 70,
      coverMm: 25,
      barMm: 12,
      fcu: 30,
      fy: 400,
      oneWay: oneWay,
    );

    test('a one-way panel is counted on its short span', () {
      final d = panel(oneWay: true);
      expect(d.transverse, isNotNull);
      expect(d.transverse!.spanM, 5, reason: 'the ribs run the short way');
      // 4 kN/m2 over 5.00 m is the clause's one rib, not the three a 9 m span
      // would have given.
      expect(d.transverse!.count, 1);
      expect(d.transverse!.spanLabel, contains('short span'));
    });

    test('a two-way panel is counted on the long span', () {
      final d = panel(oneWay: false);
      expect(d.transverse, isNotNull);
      expect(d.transverse!.spanM, 9);
      expect(d.transverse!.count, 3);
      expect(d.transverse!.spanLabel, contains('long span'));
    });
  });

  group('e and S are two numbers, and the engine reads each where it belongs', () {
    test('the rib carries the slab between centres, the sub-slab spans the clear space', () {
      final dims = _dims(e: 400, b: 120, ts: 70, t: 300);
      expect(dims.clearSpaceMm, closeTo(400, 1e-9));
      expect(dims.centreSpacingMm, closeTo(520, 1e-9));
      // A waffle states centres: the same two numbers come back the other way.
      final waffle = RibbedDimensions(
        kind: RibbedKind.waffle,
        ribSpacingMm: 520,
        ribWidthMm: 120,
        toppingMm: 70,
        depthMm: 300,
      );
      expect(waffle.centreSpacingMm, closeTo(520, 1e-9));
      expect(waffle.clearSpaceMm, closeTo(400, 1e-9));
    });
  });
}
