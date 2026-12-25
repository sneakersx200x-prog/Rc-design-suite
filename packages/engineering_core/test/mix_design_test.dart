import 'package:engineering_core/engineering_core.dart';
import 'package:test/test.dart';

void main() {
  group('the mix his file holds today', () {
    final mix = MixDesign.compute(MixInputs.fromWorkbookB501t1d4c);

    test('reproduces every cell of الخلطة Mix row 28', () {
      // B28, C28, D28, E28, G28, I28, J28, K28, L28, M28, N28, O28, P28.
      expect(mix.meanStrengthMpa, closeTo(36.56, 1e-9));
      expect(mix.waterCementRatioFromStrength, closeTo(0.46752, 1e-9));
      expect(mix.waterCementRatio, closeTo(0.46752, 1e-9));
      expect(mix.waterKgM3, closeTo(195, 1e-9));
      expect(mix.cementKgM3, closeTo(417.094455852156, 1e-6));
      expect(mix.admixtureKgM3, closeTo(0, 1e-12));
      expect(mix.aggregateVolumeFraction, closeTo(0.657589061634236, 1e-9));
      expect(mix.sandKgM3, closeTo(662.192185065676, 1e-6));
      expect(mix.gravelKgM3, closeTo(1080.41882826505, 1e-6));
      expect(mix.densityKgM3, closeTo(2354.70546918288, 1e-6));
      expect(mix.bagsPerM3, closeTo(8.34188911704312, 1e-9));
      expect(mix.sandM3PerM3, closeTo(0.413870115666047, 1e-9));
      expect(mix.gravelM3PerM3, closeTo(0.720279218843367, 1e-9));
      expect(mix.notes, isEmpty);
    });

    test('the w/c table interpolates the way the sheet does', () {
      // Exact table points, then his fcm between 35 and 40.
      expect(MixDesign.waterCementFor(20), closeTo(0.68, 1e-12));
      expect(MixDesign.waterCementFor(35), closeTo(0.48, 1e-12));
      expect(MixDesign.waterCementFor(60), closeTo(0.32, 1e-12));
      expect(MixDesign.waterCementFor(36.56), closeTo(0.46752, 1e-9));
      // Below and above the table the sheet clamps, it does not extrapolate.
      expect(MixDesign.waterCementFor(10), closeTo(0.68, 1e-12));
      expect(MixDesign.waterCementFor(80), closeTo(0.32, 1e-12));
    });
  });

  group('the branches the sheet has', () {
    MixInputs base() => MixInputs.fromWorkbookB501t1d4c;

    test('the durability ceiling caps w/c when it is lower', () {
      final mix = MixDesign.compute(
        MixInputs(
          fcuMpa: base().fcuMpa,
          slump: base().slump,
          maxAggregateMm: base().maxAggregateMm,
          stdDeviationMpa: base().stdDeviationMpa,
          sandPercent: base().sandPercent,
          minCementKgM3: base().minCementKgM3,
          sgCement: base().sgCement,
          sgSand: base().sgSand,
          sgGravel: base().sgGravel,
          sandBulkKgM3: base().sandBulkKgM3,
          gravelBulkKgM3: base().gravelBulkKgM3,
          airPercent: base().airPercent,
          k: base().k,
          maxWaterCement: 0.40,
          admixturePercent: base().admixturePercent,
        ),
      );
      expect(mix.waterCementRatio, closeTo(0.40, 1e-12));
      expect(mix.cementKgM3, closeTo(487.5, 1e-9));
      expect(mix.notes, contains('w/c held to the durability ceiling'));
    });

    test('the minimum cement governs when w/c would give less', () {
      final mix = MixDesign.compute(
        MixInputs(
          fcuMpa: base().fcuMpa,
          slump: base().slump,
          maxAggregateMm: base().maxAggregateMm,
          stdDeviationMpa: base().stdDeviationMpa,
          sandPercent: base().sandPercent,
          minCementKgM3: 450,
          sgCement: base().sgCement,
          sgSand: base().sgSand,
          sgGravel: base().sgGravel,
          sandBulkKgM3: base().sandBulkKgM3,
          gravelBulkKgM3: base().gravelBulkKgM3,
          airPercent: base().airPercent,
          k: base().k,
          maxWaterCement: base().maxWaterCement,
          admixturePercent: base().admixturePercent,
        ),
      );
      expect(mix.cementKgM3, closeTo(450, 1e-9));
      expect(mix.notes, contains('cement held to the minimum'));
    });

    test('an aggregate size the water table does not carry is refused', () {
      expect(
        () => MixDesign.compute(
          MixInputs(
            fcuMpa: 30,
            slump: SlumpClass.s50to100,
            maxAggregateMm: 25,
            stdDeviationMpa: 4,
            sandPercent: 38,
            minCementKgM3: 300,
            sgCement: 3.15,
            sgSand: 2.65,
            sgGravel: 2.65,
            sandBulkKgM3: 1600,
            gravelBulkKgM3: 1500,
            airPercent: 1.5,
            k: 1.64,
            maxWaterCement: 0.55,
            admixturePercent: 0,
          ),
        ),
        throwsArgumentError,
      );
    });

    test('the slump classes carry the water the table prints', () {
      expect(SlumpClass.s25to50.waterFor(20), 185);
      expect(SlumpClass.s50to100.waterFor(40), 175);
      expect(SlumpClass.s150to200.waterFor(40), 195);
      expect(SlumpClass.s50to100.waterFor(30), isNull);
    });
  });
}
