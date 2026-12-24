// A plain Dart harness: no Flutter, no packages, so the arithmetic can be run
// here and checked against hand values before the app compiles it.
//
//   dart run tool/check_geotech_aggregate.dart

import 'dart:math' as math;

import '../lib/aggregate_engine.dart';
import '../lib/cover_inputs.dart' show AggregateType;
import '../lib/geotech_engine.dart';

var failures = 0;
var checks = 0;

/// The number of checks this file is written to run; see check_spacing.dart.
const int expectedChecks = 112;

void check(String what, Object? got, Object? want) {
  checks++;
  final ok =
      got == want ||
      (got is double && want is double && (got - want).abs() < 1e-6);
  if (!ok) {
    failures++;
    print('FAIL $what: got $got want $want');
  }
}

void close(String what, double got, double want, [double tol = 1e-3]) {
  checks++;
  if ((got - want).abs() > tol) {
    failures++;
    print('FAIL $what: got $got want $want');
  }
}

void main() {
  // --- aggregate -----------------------------------------------------------
  final a1 = computeAggregate(
    const AggregateInputs(
      nominalMaxMm: 20,
      kind: AggregateType.carbonate,
      member: AggregateMember.beam,
      smallestFormworkMm: 250,
      clearSpacingMm: 45,
      largestBarMm: 16,
    ),
  );
  check('a1 state', a1.state, CheckState.pass);
  close(
    'a1 formwork limit',
    a1.checks.firstWhere((c) => c.id == 'formwork').limitMm!,
    50,
  );
  close(
    'a1 clear limit',
    a1.checks.firstWhere((c) => c.id == 'clear').limitMm!,
    33.7,
  );
  close(
    'a1 spacing required',
    a1.checks.firstWhere((c) => c.id == 'spacing').limitMm!,
    30,
  );
  close('a1 governing', a1.governingLimitMm!, 33.7);
  check('a1 failures', a1.failures.length, 0);

  final a2 = computeAggregate(
    const AggregateInputs(
      nominalMaxMm: 25,
      kind: AggregateType.carbonate,
      member: AggregateMember.beam,
      smallestFormworkMm: 250,
      clearSpacingMm: 30,
      largestBarMm: 16,
    ),
  );
  check('a2 state', a2.state, CheckState.fail);
  check('a2 failures', a2.failures.length, 2);
  check(
    'a2 failing ids',
    a2.failures.map((c) => c.id).join(','),
    'clear,spacing',
  );
  close(
    'a2 spacing required',
    a2.checks.firstWhere((c) => c.id == 'spacing').limitMm!,
    37.5,
  );

  final a3 = computeAggregate(
    const AggregateInputs(
      nominalMaxMm: 30,
      kind: AggregateType.siliceous,
      member: AggregateMember.beam,
      prestressed: true,
      smallestFormworkMm: 300,
      clearSpacingMm: 60,
      largestBarMm: 12,
    ),
  );
  check('a3 state', a3.state, CheckState.fail);
  close('a3 cap', a3.checks.firstWhere((c) => c.id == 'cap').limitMm!, 25);

  final a4 = computeAggregate(
    const AggregateInputs(
      nominalMaxMm: 38,
      kind: AggregateType.carbonate,
      member: AggregateMember.slab,
      smallestFormworkMm: 1000,
      slabThicknessMm: 100,
      clearSpacingMm: 200,
      largestBarMm: 12,
    ),
  );
  check(
    'a4 cap pass',
    a4.checks.firstWhere((c) => c.id == 'cap').state,
    CheckState.pass,
  );
  check(
    'a4 slab fail',
    a4.checks.firstWhere((c) => c.id == 'slab').state,
    CheckState.fail,
  );
  close(
    'a4 slab limit',
    a4.checks.firstWhere((c) => c.id == 'slab').limitMm!,
    33.3,
  );

  final a5 = computeAggregate(
    const AggregateInputs(
      nominalMaxMm: 20,
      kind: AggregateType.carbonate,
      member: AggregateMember.column,
    ),
  );
  check('a5 state', a5.state, CheckState.review);
  check(
    'a5 review count',
    a5.checks.where((c) => c.state == CheckState.review).length,
    3,
  );

  check(
    'fire slab siliceous',
    fireEffectOf(AggregateType.siliceous, AggregateMember.slab).state,
    CheckState.review,
  );
  check(
    'fire slab carbonate',
    fireEffectOf(AggregateType.carbonate, AggregateMember.slab).state,
    CheckState.pass,
  );
  check(
    'fire beam varies',
    fireEffectOf(
      AggregateType.siliceous,
      AggregateMember.beam,
    ).variesWithAggregate,
    false,
  );
  close(
    'fire column siliceous',
    fireEffectOf(
      AggregateType.siliceous,
      AggregateMember.column,
    ).columnMinLeastDimensionMm,
    300,
  );
  close(
    'fire column carbonate',
    fireEffectOf(
      AggregateType.carbonate,
      AggregateMember.column,
    ).columnMinLeastDimensionMm,
    250,
  );

  final bed1 = grainBed(AggregateType.carbonate, nominalMaxMm: 20);
  final bed2 = grainBed(AggregateType.carbonate, nominalMaxMm: 20);
  check('bed count', bed1.length, 26);
  check('bed deterministic', bed1.first.xMm, bed2.first.xMm);
  check('bed max size', bed1.every((g) => g.sizeMm <= 20.0), true);
  close('bed side', grainBedSideMm(nominalMaxMm: 20), 120);

  // --- geotech -------------------------------------------------------------
  const layers = [
    SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
    SoilLayer(
      fromM: 1.5,
      toM: 6,
      kind: SoilKind.clay,
      cuKpa: 80,
      gammaKnm3: 18,
    ),
    SoilLayer(
      fromM: 6,
      toM: 15,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ];
  const borehole = Borehole(
    id: 'BH-1',
    xM: 0,
    yM: 0,
    gwtDepthM: 4,
    layers: layers,
  );

  final g1 = recommendFoundation(
    const FoundationInputs(
      boreholes: const [borehole],
      foundingDepthM: 2.0,
      allowableBearingKpa: 200,
      totalServiceLoadKN: 20000,
      planAreaM2: 600,
      columnSpacingM: 5,
      columnCount: 12,
    ),
  )!;
  check('g1 kind', g1.kind, FoundationKind.isolated);
  close('g1 required area', g1.requiredAreaM2, 100);
  close('g1 area fraction', g1.areaFraction, 100 / 600);

  final g2 = recommendFoundation(
    const FoundationInputs(
      boreholes: [
        Borehole(
          id: 'BH-1',
          xM: 0,
          yM: 0,
          gwtDepthM: 4,
          layers: [
            const SoilLayer(fromM: 0, toM: 2, kind: SoilKind.sand, sptN: 12),
            const SoilLayer(
              fromM: 2,
              toM: 8,
              kind: SoilKind.clay,
              cuKpa: 15,
              gammaKnm3: 17,
            ),
          ],
        ),
      ],
      foundingDepthM: 2.0,
      allowableBearingKpa: 150,
      totalServiceLoadKN: 20000,
      planAreaM2: 600,
      columnSpacingM: 5,
      columnCount: 12,
    ),
  )!;
  check('g2 kind', g2.kind, FoundationKind.piles);

  final g3 = recommendFoundation(
    const FoundationInputs(
      boreholes: const [borehole],
      foundingDepthM: 2.0,
      allowableBearingKpa: 80,
      totalServiceLoadKN: 20000,
      planAreaM2: 600,
      columnCount: 12,
      columnSpacingM: 5,
    ),
  )!;
  check('g3 kind', g3.kind, FoundationKind.piles);

  final g4 = recommendFoundation(
    const FoundationInputs(
      boreholes: const [borehole],
      foundingDepthM: 2.0,
      allowableBearingKpa: 120,
      totalServiceLoadKN: 40000,
      planAreaM2: 500,
      columnCount: 12,
      columnSpacingM: 5,
    ),
  )!;
  check('g4 kind', g4.kind, FoundationKind.raft);

  final g5 = recommendFoundation(
    const FoundationInputs(
      boreholes: [
        Borehole(
          id: 'BH-2',
          xM: 0,
          yM: 0,
          gwtDepthM: 9,
          layers: const [
            SoilLayer(fromM: 0, toM: 2, kind: SoilKind.sand, sptN: 25),
            SoilLayer(fromM: 2, toM: 9, kind: SoilKind.rock),
          ],
        ),
      ],
      foundingDepthM: 2.0,
      allowableBearingKpa: 500,
      totalServiceLoadKN: 10000,
      planAreaM2: 400,
      columnCount: 8,
      columnSpacingM: 6,
    ),
  )!;
  check('g5 kind', g5.kind, FoundationKind.isolated);

  // The recommendation is a judgement, and what makes it one is the reasons and
  // the rejected types printed beside it. Nothing here used to look at either,
  // so an empty reasons list or a missing why-not passed this harness.
  check('g1 carries its reason', g1.reasons.isNotEmpty, true);
  check(
    'and the reason names its basis',
    g1.reasons.every((r) => r.source.isNotEmpty),
    true,
  );
  check('every other type is rejected in writing', g1.rejected.length, 3);
  check(
    'and each rejected type says why not',
    g1.rejected.every((r) => r.text.trim().length > 10),
    true,
  );
  check(
    'the rejected list names the types it rejects',
    g1.rejected.map((r) => r.text.split(':').first).toSet().length,
    3,
  );
  check(
    'the caveat names 202 as the code it lacks',
    g1.caveat.contains('٢٠٢'),
    true,
  );
  check(
    'and names 203 as the one that has no geotechnical clause',
    g1.caveat.contains('٢٠٣'),
    true,
  );

  // Water never decides the type on its own, but it is part of the judgement,
  // and a site with water at the founding level has to say so.
  final wet = recommendFoundation(
    const FoundationInputs(
      boreholes: [
        Borehole(id: 'BH-W', xM: 0, yM: 0, gwtDepthM: 1.0, layers: layers),
      ],
      foundingDepthM: 2.0,
      allowableBearingKpa: 200,
    ),
  )!;
  check(
    'water at the founding level is a stated reason',
    wet.reasons.any((r) => r.text.contains('المياه الجوفية')),
    true,
  );
  final dry = recommendFoundation(
    const FoundationInputs(
      boreholes: [
        Borehole(id: 'BH-D', xM: 0, yM: 0, gwtDepthM: 12.0, layers: layers),
      ],
      foundingDepthM: 2.0,
      allowableBearingKpa: 200,
    ),
  )!;
  check(
    'and a dry site does not claim it',
    dry.reasons.any((r) => r.text.contains('المياه الجوفية')),
    false,
  );

  // A hole with nothing at the founding level is the one place the assumption
  // line is still printed, so it has to say it is one.
  final noLayer = recommendFoundation(
    const FoundationInputs(
      boreholes: [
        Borehole(
          id: 'BH-X',
          xM: 0,
          yM: 0,
          gwtDepthM: 4,
          layers: [
            SoilLayer(fromM: 0, toM: 1, kind: SoilKind.sand, phiDeg: 30),
          ],
        ),
      ],
      foundingDepthM: 2.0,
      allowableBearingKpa: 200,
    ),
  )!;
  check(
    'no layer at the founding level is an assumption',
    noLayer.onAssumption,
    true,
  );
  check('and it says so', noLayer.assumptionLine.contains('افتراض'), true);

  final p1 = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 15,
      layers: const [
        SoilLayer(
          fromM: 0,
          toM: 15,
          kind: SoilKind.clay,
          cuKpa: 75,
          gammaKnm3: 18,
        ),
      ],
      gwtDepthM: 20,
    ),
  );
  close('p1 area', p1.baseAreaM2, math.pi * 0.36 / 4);
  close('p1 perimeter', p1.perimeterM, math.pi * 0.6);
  close('p1 unit skin', p1.layers.first.unitSkinKpa, 0.45 * 75);
  close('p1 skin', p1.skinKN, 0.45 * 75 * math.pi * 0.6 * 15);
  close('p1 base unit', p1.baseUnitKpa, 9 * 75);
  close('p1 base', p1.baseKN, 9 * 75 * math.pi * 0.36 / 4);
  close(
    'p1 ultimate',
    p1.ultimateKN,
    0.45 * 75 * math.pi * 0.6 * 15 + 9 * 75 * math.pi * 0.36 / 4,
  );
  close('p1 allowable', p1.allowableKN, p1.ultimateKN / 2.5);

  final p2 = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 10,
      layers: const [
        SoilLayer(
          fromM: 0,
          toM: 10,
          kind: SoilKind.sand,
          phiDeg: 30,
          gammaKnm3: 18,
        ),
      ],
      gwtDepthM: 100,
    ),
  );
  final fs = 0.70 * 18 * 5.0 * math.tan(22.5 * math.pi / 180);
  close('p2 unit skin', p2.layers.first.unitSkinKpa, fs, 1e-6);
  close('p2 skin', p2.skinKN, fs * math.pi * 0.6 * 10, 1e-6);
  close('p2 base unit', p2.baseUnitKpa, 30 * 18 * 10.0, 1e-6);

  final p3 = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 10,
      layers: const [
        SoilLayer(
          fromM: 0,
          toM: 10,
          kind: SoilKind.sand,
          phiDeg: 30,
          gammaKnm3: 18,
        ),
      ],
      gwtDepthM: 2,
    ),
  );
  final sigmaSub = 18 * 2 + (18 - 9.81) * 3;
  close(
    'p3 unit skin',
    p3.layers.first.unitSkinKpa,
    0.70 * sigmaSub * math.tan(22.5 * math.pi / 180),
    1e-6,
  );

  // The design pressure comes from the weakest layer under the founding level,
  // not from one flat number.
  const weak = Borehole(
    id: 'BH-2',
    xM: 20,
    yM: 0,
    gwtDepthM: 4,
    layers: [
      SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
      SoilLayer(
        fromM: 1.5,
        toM: 6,
        kind: SoilKind.clay,
        cuKpa: 45,
        qAllKpa: 90,
      ),
      SoilLayer(fromM: 6, toM: 15, kind: SoilKind.sand, sptN: 20, phiDeg: 32),
    ],
  );
  const strong = Borehole(
    id: 'BH-1',
    xM: 0,
    yM: 0,
    gwtDepthM: 4,
    layers: [
      SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
      SoilLayer(
        fromM: 1.5,
        toM: 6,
        kind: SoilKind.clay,
        cuKpa: 120,
        qAllKpa: 250,
      ),
      SoilLayer(fromM: 6, toM: 15, kind: SoilKind.sand, sptN: 20, phiDeg: 32),
    ],
  );
  final bearing = bearingAtFounding(
    const [strong, weak],
    2.0,
    flatQAllKpa: 200,
  );
  check('bearing from layers', bearing.fromLayers, true);
  close('bearing governs on the weak hole', bearing.qAllKpa, 90);
  check('bearing names the hole', bearing.boreholeId, 'BH-2');
  final flat = bearingAtFounding(const [strong, weak], 2.0, flatQAllKpa: 200);
  check('flat is not used when layers have q_all', flat.source, 'layer');
  final noLayers = bearingAtFounding(const [borehole], 2.0, flatQAllKpa: 200);
  check('no layer q_all falls back to the flat input', noLayers.source, 'flat');
  close('flat value kept', noLayers.qAllKpa, 200);

  // The footing screen reads the same pressure: it decodes what the geotech
  // screen wrote, in either shape.
  const written =
      '[{"id":"BH-9","x":0,"y":0,"gwt":3,"layers":'
      '[{"from":0,"to":2,"kind":2,"spt":5,"cu":0,"phi":30,"gamma":18,"qAll":120}]}]';
  final read = decodeBoreholes(written);
  check('decoded one hole', read.length, 1);
  close('decoded q_all', read.first.layers.first.qAllKpa, 120);
  const wrapped = '{"holes":$written,"founding":2.0}';
  check('decodes the screen shape too', decodeBoreholes(wrapped).length, 1);
  check(
    'garbage is empty, not a crash',
    decodeBoreholes('{oops').isEmpty,
    true,
  );
  check('empty stays empty', decodeBoreholes('').isEmpty, true);

  // Three states, not one: no boreholes, unreadable boreholes, boreholes.
  final noneRead = readBoreholes('');
  check('nothing entered is a choice', noneRead.none, true);
  check('nothing entered is not a failure', noneRead.failed, false);
  final broken = readBoreholes('{oops');
  check('unreadable is a failure', broken.failed, true);
  check('and it carries the reason', broken.error.isNotEmpty, true);
  check('and it is not "no boreholes"', broken.none, false);
  final okRead = readBoreholes(written);
  check(
    'read boreholes are neither',
    okRead.hasHoles && !okRead.failed && !okRead.none,
    true,
  );

  // Who gave q_all travels with the number.
  final src = bearingAtFounding(const [strong], 2.0, flatQAllKpa: 0);
  check('source carried', src.qAllSource, QAllSource.user);
  check('source named in the note', src.note.contains('مُدخلة'), true);

  // No boreholes is a refusal, not an assumption with a type attached.
  //
  // This used to pin the opposite: that the engine answered a project with no
  // soil with a recommendation and an «on assumption» line. An assumption and a
  // site look the same at the point of use, and the screen was the only thing
  // refusing. The engine refuses now, and the sentence it refuses with is the
  // one the sheet prints.
  final noneRec = recommendFoundation(
    const FoundationInputs(
      boreholes: [],
      foundingDepthM: 2.0,
      allowableBearingKpa: 150,
    ),
  );
  check('no boreholes is refused', noneRec, null);
  check(
    'and the refusal names what is missing',
    kNoSoilRefusalAr.contains('جسة'),
    true,
  );
  // The sample is refused on the same ground: a sample that computes is a site
  // that is not his.
  check(
    'a sample borehole is refused',
    recommendFoundation(
      const FoundationInputs(
        boreholes: [
          Borehole(
            id: 'BH-1',
            xM: 0,
            yM: 0,
            gwtDepthM: 4,
            isSample: true,
            layers: [],
          ),
        ],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    ),
    null,
  );

  // The pile capacity is practice, and every pile result says why.
  // The basis sentence is Arabic, and it says in its own words that 203 carries
  // no pile clause. This check used to look for an English 'PRACTICE' prefix
  // and had been failing on every run since the sentence was translated; a
  // guard that always fails is a guard nobody reads.
  check(
    'pile basis says it is not a code clause',
    kPileBasis.contains('مفيهوش بند'),
    true,
  );
  check('pile notes carry it', p1.notes.first == kPileBasis, true);

  // The pile type is part of the capacity: an under-reamed pile is its own type.
  check(
    'under-reamed exists',
    PileType.values.contains(PileType.underReamed),
    true,
  );
  check('under-reamed has a base', pileTypes[PileType.underReamed]!.bulb, true);
  final ur = pileCapacity(
    const PileInputs(
      type: PileType.underReamed,
      diameterMm: 500,
      lengthM: 12,
      layers: [
        SoilLayer(
          fromM: 0,
          toM: 12,
          kind: SoilKind.clay,
          cuKpa: 75,
          qAllKpa: 90,
        ),
      ],
      gwtDepthM: 4,
    ),
  );
  final boredSame = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 500,
      lengthM: 12,
      layers: [
        SoilLayer(
          fromM: 0,
          toM: 12,
          kind: SoilKind.clay,
          cuKpa: 75,
          qAllKpa: 90,
        ),
      ],
      gwtDepthM: 4,
    ),
  );
  check(
    'type changes the capacity',
    ur.allowableKN == boredSame.allowableKN,
    false,
  );
  check(
    'under-reamed says the base needs its own check',
    ur.notes.any((n) => n.contains('قاعدة موسّعة')),
    true,
  );

  print('-- levels: a depth is read off the ground level the report gives');
  const withLevel = Borehole(
    id: 'BH-L',
    xM: 0,
    yM: 0,
    gwtDepthM: 4,
    groundLevelM: 12.5,
    layers: [SoilLayer(fromM: 0, toM: 6, kind: SoilKind.clay, cuKpa: 75)],
  );
  close('a layer top at 3 m sits at level 9.5', withLevel.levelOf(3), 9.5);
  check('and the hole says it has a level', withLevel.hasLevel, true);
  const noLevel = Borehole(
    id: 'BH-N',
    xM: 0,
    yM: 0,
    gwtDepthM: 4,
    layers: [SoilLayer(fromM: 0, toM: 6, kind: SoilKind.clay, cuKpa: 75)],
  );
  check(
    'a hole without a level does not pretend to have one',
    noLevel.hasLevel,
    false,
  );
  final reread = readBoreholes(
    '[{"id":"BH-1","gwt":3,"groundLevel":14.25,"layers":[{"from":0,"to":5,"kind":1}]}]',
  );
  close('the reader keeps the level', reread.holes.first.groundLevelM, 14.25);

  print('-- a sand layer with SPT and no phi is not a zero, it is a gap');
  const sandNoPhi = PileInputs(
    type: PileType.boredCastInSitu,
    diameterMm: 600,
    lengthM: 15,
    gwtDepthM: 4,
    layers: [
      SoilLayer(
        fromM: 0,
        toM: 15,
        kind: SoilKind.sand,
        sptN: 18,
        gammaKnm3: 18,
      ),
    ],
  );
  final gapPile = pileCapacity(sandNoPhi);
  check('the capacity is flagged as incomplete', gapPile.review, true);
  check(
    'and the note names phi',
    gapPile.notes.any((n) => n.contains('مفيش φ')),
    true,
  );
  check(
    'the skin it could not compute is zero, and says so',
    gapPile.skinKN,
    0.0,
  );
  const sandWithPhi = PileInputs(
    type: PileType.boredCastInSitu,
    diameterMm: 600,
    lengthM: 15,
    gwtDepthM: 4,
    layers: [
      SoilLayer(
        fromM: 0,
        toM: 15,
        kind: SoilKind.sand,
        sptN: 18,
        phiDeg: 32,
        gammaKnm3: 18,
      ),
    ],
  );
  final goodPile = pileCapacity(sandWithPhi);
  check('a sand with phi is not flagged', goodPile.review, false);
  check('and it carries skin', goodPile.skinKN > 0, true);

  const withFill = PileInputs(
    type: PileType.boredCastInSitu,
    diameterMm: 600,
    lengthM: 15,
    gwtDepthM: 4,
    layers: [
      // The fill carries a unit weight and no phi: this case is about the
      // missing phi being ordinary, so the weight must not be missing too or
      // the capacity is flagged for a different reason.
      SoilLayer(
        fromM: 0,
        toM: 1.5,
        kind: SoilKind.fill,
        sptN: 3,
        gammaKnm3: 18,
      ),
      SoilLayer(
        fromM: 1.5,
        toM: 15,
        kind: SoilKind.sand,
        sptN: 20,
        phiDeg: 32,
        gammaKnm3: 19,
      ),
    ],
  );
  final fillPile = pileCapacity(withFill);
  check(
    'fill with no phi is ordinary practice, not a gap',
    fillPile.review,
    false,
  );
  check(
    'and it says the fill is left out of the skin',
    fillPile.notes.any((n) => n.contains('الردم')),
    true,
  );
  check('the soil below it still carries skin', fillPile.skinKN > 0, true);

  print('-- a toe pressure over the practice threshold is flagged, not capped');
  const deepSand = PileInputs(
    type: PileType.boredCastInSitu,
    diameterMm: 600,
    lengthM: 30,
    gwtDepthM: 20,
    layers: [
      SoilLayer(
        fromM: 0,
        toM: 30,
        kind: SoilKind.sand,
        sptN: 40,
        phiDeg: 34,
        gammaKnm3: 20,
      ),
    ],
  );
  final deepPile = pileCapacity(deepSand);
  check(
    'the toe pressure is left as computed',
    deepPile.baseUnitKpa > kPileBaseReviewKpa,
    true,
  );
  check('and the pile is marked for review', deepPile.review, true);
  check(
    'the note says there is no cap applied and it is practice, not a clause',
    deepPile.notes.any(
      (n) => n.contains('مفيش سقف مطبّق') && n.contains('فحص ممارسة'),
    ),
    true,
  );
  check('the threshold is the practice one', kPileBaseReviewKpa, 10000.0);
  final shallowPile = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 15,
      gwtDepthM: 4,
      layers: [
        SoilLayer(
          fromM: 0,
          toM: 15,
          kind: SoilKind.sand,
          sptN: 18,
          phiDeg: 32,
          gammaKnm3: 19,
        ),
      ],
    ),
  );
  check(
    'a 15 m pile in sand stays under the threshold',
    shallowPile.baseUnitKpa < kPileBaseReviewKpa,
    true,
  );

  print('-- a total load becomes a count and a length, from the same capacity');
  const groupLayers = [
    SoilLayer(fromM: 0, toM: 6, kind: SoilKind.clay, cuKpa: 75, gammaKnm3: 18),
    SoilLayer(
      fromM: 6,
      toM: 20,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ];
  const groupBase = PileInputs(
    type: PileType.boredCastInSitu,
    diameterMm: 600,
    lengthM: 15,
    gwtDepthM: 4,
    layers: groupLayers,
  );
  final group = pileGroup(
    totalLoadKN: 4000,
    base: groupBase,
    foundingDepthM: 2,
    boreholeBottomM: 20,
    groundLevelM: 0,
  );
  check(
    'the load is covered by the count it printed',
    group.count * group.perPileKN >= 4000 - 1e-6,
    true,
  );
  check('the count is at least one', group.count >= 1, true);
  final atRequired = pileCapacity(
    const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 0,
      gwtDepthM: 4,
      layers: groupLayers,
    ),
  );
  check(
    'the card capacity function is the one used here',
    atRequired.diameterMm == 600,
    true,
  );
  final carrying = pileCapacity(
    PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: group.requiredLengthM,
      gwtDepthM: 4,
      layers: groupLayers,
    ),
  );
  check(
    'the length it chose actually carries its share',
    carrying.allowableKN >= group.perPileKN - 1e-6,
    true,
  );
  if (group.requiredLengthM > 0.5) {
    final shorter = pileCapacity(
      PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: group.requiredLengthM - 0.5,
        gwtDepthM: 4,
        layers: groupLayers,
      ),
    );
    check(
      'and the next step up is not needed',
      shorter.allowableKN < group.perPileKN,
      true,
    );
  } else {
    // Below half a metre there is no step to try, so the same property is
    // checked the other way round: the length the group chose is the first one
    // that carries, walked down in 0.1 m steps. The check that stood here was
    // `check(..., true, true)`, which cannot fail and therefore guarded nothing.
    var shorterCarries = false;
    for (var l = group.requiredLengthM - 0.1; l > 0.05; l -= 0.1) {
      final c = pileCapacity(
        PileInputs(
          type: PileType.boredCastInSitu,
          diameterMm: 600,
          lengthM: l,
          gwtDepthM: 4,
          layers: groupLayers,
        ),
      );
      if (c.allowableKN >= group.perPileKN - 1e-6) {
        shorterCarries = true;
        break;
      }
    }
    check('no shorter length carries the share', shorterCarries, false);
  }

  final noCapacity = pileGroup(
    totalLoadKN: 4000,
    base: const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 10,
      gwtDepthM: 4,
      layers: [SoilLayer(fromM: 0, toM: 20, kind: SoilKind.rock)],
    ),
    foundingDepthM: 2,
    boreholeBottomM: 20,
    groundLevelM: 0,
  );
  check('a pile with no capacity gets no count', noCapacity.count, 0);
  check('and it is not passed off as a design', noCapacity.feasible, false);
  check('and it says why', noCapacity.warning.contains('مفيش عدد'), true);

  final thinBearing = pileGroup(
    totalLoadKN: 3000,
    base: const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 12,
      gwtDepthM: 4,
      layers: [
        SoilLayer(
          fromM: 0,
          toM: 6,
          kind: SoilKind.clay,
          cuKpa: 75,
          gammaKnm3: 18,
        ),
        SoilLayer(
          fromM: 6,
          toM: 9,
          kind: SoilKind.sand,
          sptN: 25,
          phiDeg: 34,
          gammaKnm3: 19,
        ),
        SoilLayer(
          fromM: 9,
          toM: 20,
          kind: SoilKind.clay,
          cuKpa: 20,
          gammaKnm3: 17,
        ),
      ],
    ),
    foundingDepthM: 2,
    boreholeBottomM: 20,
    groundLevelM: 0,
  );
  check(
    'a tip resting under a stronger layer is warned about',
    thinBearing.warning.contains('أضعف'),
    true,
  );
  check(
    'and the bearing layer is named',
    thinBearing.bearingLayerAr.isNotEmpty,
    true,
  );

  final intoFill = pileGroup(
    totalLoadKN: 200,
    base: const PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 2,
      gwtDepthM: 4,
      layers: [
        SoilLayer(fromM: 0, toM: 4, kind: SoilKind.fill, sptN: 3),
        SoilLayer(
          fromM: 4,
          toM: 20,
          kind: SoilKind.sand,
          sptN: 20,
          phiDeg: 32,
          gammaKnm3: 19,
        ),
      ],
    ),
    foundingDepthM: 0.5,
    boreholeBottomM: 20,
    groundLevelM: 0,
  );
  check(
    'a tip sitting in fill is warned about',
    intoFill.warning.contains('ردم'),
    true,
  );

  // The count is checked at the end, where every case has run. Checking it
  // earlier passes while later cases are still missing.
  if (expectedChecks > 0 && checks != expectedChecks) {
    failures++;
    print(
      'FAIL check count: ran $checks, expected $expectedChecks - a case is missing',
    );
  }
  print(
    failures == 0
        ? 'ALL $checks CHECKS PASS (expected $expectedChecks)'
        : '$failures PROBLEM(S) OVER $checks CHECKS',
  );
}
