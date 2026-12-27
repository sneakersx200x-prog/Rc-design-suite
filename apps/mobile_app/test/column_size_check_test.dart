import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

// The check has to be able to fail. A check that cannot fail is decoration, so
// this holds both halves: it passes on the engine's own sections, and it fails
// when one group is forced one grid step below what its demand needs.

const _config = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);

void main() {
  test(
    'every published size carries its own demand, and prints the three facts',
    () {
      final design = modelColumnDesign(
        BuildingModel(),
        _config,
        const {},
        // The section map is left null, as the app leaves it: an explicitly
        // empty map says "this design has no sections", and the frame refuses
        // it by name. Null says "the design's own sections, from the start".
        null,
      );
      expect(design.groups, isNotEmpty);
      for (final g in design.groups) {
        expect(g.publishedCarriesDemand, isTrue, reason: g.code);
        // The three facts the card prints are all at the published size: the
        // size, the demand at that size and the capacity at that size.
        expect(g.bMm, greaterThan(0));
        expect(g.hMm, greaterThan(0));
        expect(
          g.pdKN,
          greaterThan(0),
          reason: '${g.code} has no demand at its own size',
        );
        expect(
          g.pCapKN,
          greaterThan(0),
          reason: '${g.code} has no capacity at its own size',
        );
        expect(g.pdKN, lessThanOrEqualTo(g.pCapKN + 1e-9), reason: g.code);
      }
    },
  );

  test('the check fails when one group is forced one grid step down, and passes again when restored', () {
    final model = BuildingModel();
    final base = modelColumnDesign(model, _config, const {}, null);
    // Pick a row whose demand asks for its published size, so one step down is
    // one step short of its demand.
    final target = base.groups.firstWhere(
      (g) => g.requiredBAtSizeMm == g.bMm && g.bMm - 50 >= _config.minDimMm,
    );
    final b = target.bMm - 50;
    final h = target.hMm - 50;
    expect(b, greaterThanOrEqualTo(_config.minDimMm));

    final forced = modelColumnDesign(model, _config, {
      '${target.code}:b': b,
      '${target.code}:h': h,
    }, null);
    final row = forced.groups.firstWhere((g) => g.code == target.code);

    expect(row.bMm, b, reason: 'the override must reach the published size');
    expect(
      row.publishedCarriesDemand,
      isFalse,
      reason: '${row.code} at $b x $h must fail the check',
    );
    // And it fails for the reason the check names: the demand at that size asks
    // for more than the size.
    expect(row.requiredBAtSizeMm, greaterThan(row.bMm));
    // ignore: avoid_print
    print(
      'FORCED ${row.code} published ${row.bMm.round()}x${row.hMm.round()} '
      'needs ${row.requiredBAtSizeMm.round()}x${row.requiredHAtSizeMm.round()} '
      'Pd ${row.pdKN.toStringAsFixed(1)} Pcap ${row.pCapKN.toStringAsFixed(1)} '
      'carries ${row.publishedCarriesDemand}',
    );

    // Restoring the engine's own size restores the pass.
    final restored = modelColumnDesign(model, _config, const {}, null);
    expect(
      restored.groups
          .firstWhere((g) => g.code == target.code)
          .publishedCarriesDemand,
      isTrue,
    );
  });

  test('the check is not the axial utilisation under another name', () {
    // A section that carries its axial load can still be one grid step short of
    // the size its own demand asks for, and the check has to say so.
    final model = BuildingModel();
    final base = modelColumnDesign(model, _config, const {}, null);
    final target = base.groups.firstWhere(
      (g) => g.requiredBAtSizeMm == g.bMm && g.bMm - 50 >= _config.minDimMm,
    );
    final forced = modelColumnDesign(model, _config, {
      '${target.code}:b': target.bMm - 50,
      '${target.code}:h': target.hMm - 50,
    }, null);
    final row = forced.groups.firstWhere((g) => g.code == target.code);
    expect(
      row.axialUtil,
      lessThan(1.0),
      reason: 'this row is chosen so the axial ratio alone would pass it',
    );
    expect(row.publishedCarriesDemand, isFalse);
  });
}
