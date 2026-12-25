import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/cover_inputs.dart';

// His four covers, his numbers, and the code's requirement at two hours. The
// app reports the comparison; it never moves his value to make a check pass.

void main() {
  test('the defaults are his own entries, not the code minima', () {
    const c = CoverInputs();
    expect(c.slabMm, 20);
    expect(c.beamMm, 25);
    expect(c.columnMm, 25);
    expect(c.footingMm, 50);
  });

  test('at two hours the required covers are the tables\' own numbers', () {
    const c = CoverInputs();
    expect(c.slab.fireMinimumMm, 25, reason: 'جدول ٢-٢٥');
    expect(c.beam.fireMinimumMm, 30, reason: 'جدول ٢-٢٦');
    expect(c.column.fireMinimumMm, 40, reason: 'جدول ٢-٢٨');
    expect(
      c.footing.fireMinimumMm,
      0,
      reason: 'no fire table applies to a footing',
    );
    expect(CoverInputs.firePeriodHours, 2);
    // The citations are the 2025 print's own numbers, not 2-26 and 2-28.
    expect(c.beam.tableName, contains('2-26'));
    expect(c.column.tableName, contains('2-28'));
    expect(c.slab.tableName, contains('2-25'));
    expect(c.beam.table, contains('2-4-4-3-2-2'));
  });

  test('plaster adds 0.6 of its thickness, capped at 25 for insulating', () {
    final cement = const CoverInputs().withPlaster(
      'column',
      25,
      PlasterType.cementMortar,
    );
    expect(cement.column.plasterEquivalentMm, closeTo(15, 1e-9));
    expect(cement.column.effectiveCoverMm, closeTo(40, 1e-9));
    expect(cement.column.meetsWithPlaster, isTrue);
    expect(cement.column.meetsOnPlainCover, isFalse);

    final insulating = const CoverInputs().withPlaster(
      'column',
      60,
      PlasterType.lightweightInsulating,
    );
    expect(
      insulating.column.plasterEquivalentMm,
      closeTo(25, 1e-9),
      reason: 'lightweight insulating plaster is capped at 25 mm',
    );
  });

  test('his 25 mm column passes only through 25 mm of cement plaster', () {
    const plain = CoverInputs();
    expect(plain.column.belowFireMinimum, isTrue);
    final plastered = plain.withPlaster('column', 25, PlasterType.cementMortar);
    expect(plastered.column.meetsWithPlaster, isTrue);
    expect(plastered.column.belowFireMinimum, isFalse);
    expect(
      plastered.verdictLine(plastered.column),
      contains('closes only through plaster'),
    );
  });

  test('the column least dimension follows the aggregate', () {
    const c = CoverInputs();
    expect(c.columnMinimumLeastDimensionMm, 250, reason: 'carbonate');
    expect(c.columnDimensionOk, isTrue, reason: '300 >= 250');
    final siliceous = c.withGeometry(aggregate: AggregateType.siliceous);
    expect(siliceous.columnMinimumLeastDimensionMm, 300);
    expect(
      siliceous.withGeometry(columnLeastDimensionMm: 250).columnDimensionOk,
      isFalse,
    );
  });

  test('the beam width follows its continuity', () {
    const c = CoverInputs();
    expect(c.beamMinimumWidthMm, 180, reason: 'continuous');
    expect(c.beamWidthOk, isTrue);
    final simply = c.withGeometry(beamContinuous: false);
    expect(simply.beamMinimumWidthMm, 250);
    expect(simply.withGeometry(beamWidthMm: 200).beamWidthOk, isFalse);
  });

  test('his numbers fail where they fail, and only there', () {
    const c = CoverInputs();
    expect(c.slab.belowFireMinimum, isTrue, reason: '20 < 25');
    expect(c.beam.belowFireMinimum, isTrue, reason: '25 < 30');
    expect(c.column.belowFireMinimum, isTrue, reason: '25 < 40');
    expect(c.footing.belowFireMinimum, isFalse);
    expect(c.failingElements, 3);
  });

  test('one element passing on plain cover, one only through plaster', () {
    // A beam at 30 mm plain, and his column at 25 mm plus 25 mm of cement
    // plaster: the two cases the card has to show.
    final c = const CoverInputs()
        .withValue('beam', 30)
        .withPlaster('column', 25, PlasterType.cementMortar);
    expect(c.beam.meetsOnPlainCover, isTrue);
    expect(c.beam.meetsWithPlaster, isFalse);
    expect(c.verdictLine(c.beam), contains('on plain cover'));
    expect(c.column.meetsOnPlainCover, isFalse);
    expect(c.column.meetsWithPlaster, isTrue);
    expect(c.failingElements, 1, reason: 'only the slab is still short');
  });

  test('the verdict line prints the requirement beside his value', () {
    const c = CoverInputs();
    expect(c.verdictLine(c.beam), contains('25 mm'));
    expect(c.verdictLine(c.beam), contains('30 mm'));
    expect(c.verdictLine(c.beam), contains('2-26'));
    expect(c.verdictLine(c.footing), contains('no fire requirement applies'));
  });

  test('a value he raises past the requirement passes that element alone', () {
    final c = const CoverInputs().withValue('column', 40);
    expect(c.column.meetsOnPlainCover, isTrue);
    expect(c.beam.belowFireMinimum, isTrue, reason: 'the beam is untouched');
    expect(c.failingElements, 2);
  });

  test('the floor is reported, and the field still holds his number', () {
    final c = const CoverInputs().withValue('beam', 10);
    expect(c.beam.mm, 10, reason: 'his entry stays his entry');
    expect(
      c.beam.belowAbsoluteMinimum,
      isTrue,
      reason: 'under the durability floor',
    );
  });
}
