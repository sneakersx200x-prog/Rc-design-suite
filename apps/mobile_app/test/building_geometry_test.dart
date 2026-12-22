import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// The picture is the model's own numbers. Two buildings that differ in bays or
// storeys must not draw the same shape, and the check is on the projected
// outline, not on a flag: a drawing that does not change when the numbers
// change is a lie.

void main() {
  test('a wider bay draws a wider building', () {
    final five = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    final eight = BuildingModel(xSpans: const [8, 8, 8], ySpans: const [6, 6]);
    final a = outlineExtent(projectedOutline(five));
    final b = outlineExtent(projectedOutline(eight));
    expect(
      b.width,
      greaterThan(a.width * 1.3),
      reason: '8 m bays against 5 m: ${b.width} vs ${a.width}',
    );
    // The plan's fixed parts - the stair tower's 3 m and the balcony's 1.4 m -
    // do not scale with the bays, so the ratio is diluted; the absolute growth
    // is what proves the bays reached the picture.
    expect(
      b.width - a.width,
      greaterThan(5.0),
      reason:
          'three bays of 5 m become three of 8 m: '
          '${(b.width - a.width).toStringAsFixed(2)} m wider',
    );
  });

  test('more storeys draw a taller building', () {
    final three = BuildingModel(floors: 3, storeyHeightM: 3.1);
    final six = BuildingModel(floors: 6, storeyHeightM: 3.1);
    final a = outlineExtent(projectedOutline(three));
    final b = outlineExtent(projectedOutline(six));
    // Three more storeys at 3.1 m are 9.3 m of building; the plan's own
    // projected depth is in the extent too, so the difference is the storeys.
    expect(
      b.height - a.height,
      greaterThan(8.0),
      reason:
          'three more storeys: '
          '${(b.height - a.height).toStringAsFixed(2)} m taller',
    );
  });

  test('a deeper plan draws a deeper building', () {
    final shallow = BuildingModel(ySpans: const [4, 4]);
    final deep = BuildingModel(ySpans: const [7, 7]);
    final a = outlineExtent(projectedOutline(shallow));
    final b = outlineExtent(projectedOutline(deep));
    expect(
      b.width,
      greaterThan(a.width),
      reason: 'the plan depth moves the outline too: ${b.width} vs ${a.width}',
    );
  });

  test('the same model draws the same outline twice', () {
    final m = BuildingModel(xSpans: const [5, 5], ySpans: const [6, 6]);
    final a = projectedOutline(m);
    final b = projectedOutline(m);
    expect(a.length, b.length);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].dx, closeTo(b[i].dx, 1e-9));
      expect(a[i].dy, closeTo(b[i].dy, 1e-9));
    }
  });

  test('a taller storey draws taller than a shorter one', () {
    final low = BuildingModel(floors: 5, storeyHeightM: 2.8);
    final high = BuildingModel(floors: 5, storeyHeightM: 3.6);
    final a = outlineExtent(projectedOutline(low));
    final b = outlineExtent(projectedOutline(high));
    expect(
      b.height,
      greaterThan(a.height),
      reason: 'storey height must reach the picture',
    );
  });
}
