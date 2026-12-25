import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/line_solver.dart';

/// The peak of an influence line is read at the section itself, so it must
/// equal the closed form and not the nearest sample. L = 6 m, section at 2.5 m.
void main() {
  final model = LineModel(
    nodes: const [
      LineNode(x: 0, y: 0, support: SupportKind.pin),
      LineNode(x: 6, y: 0, support: SupportKind.roller),
    ],
    members: const [LineMember(i: 0, j: 1)],
  );

  test('the moment peak at the section is x(L-x)/L', () {
    final l = influenceAtSection(model, 0, 2.5, ResponseKind.moment);
    expect(l.maxOrdinate, closeTo(2.5 * 3.5 / 6, 1e-6)); // 1.458333
    expect(l.maxAtM, closeTo(2.5, 1e-6));
  });

  test('the shear peak at the section is max(x/L, (L-x)/L)', () {
    final l = influenceAtSection(model, 0, 2.5, ResponseKind.shear);
    expect(l.maxOrdinate, closeTo(3.5 / 6, 1e-6)); // 0.583333
    expect(l.minOrdinate, closeTo(-2.5 / 6, 1e-6));
    expect(l.maxAtM, closeTo(2.5, 1e-3));
  });

  test('the axial peak on a straight span with a vertical load is zero', () {
    final l = influenceAtSection(model, 0, 2.5, ResponseKind.axial);
    expect(l.maxOrdinate.abs(), lessThan(1e-6));
    expect(l.minOrdinate.abs(), lessThan(1e-6));
  });

  test('the reaction peak is 1 when the load stands on the support', () {
    final l = influenceOfReaction(model, 0, path: const [0], samples: 24);
    expect(l.maxOrdinate, closeTo(1, 1e-6));
    expect(l.minOrdinate, closeTo(0, 1e-6));
  });
}
