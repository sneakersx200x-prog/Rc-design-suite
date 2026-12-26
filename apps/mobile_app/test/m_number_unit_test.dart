import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/widgets.dart';

// The unit never stands in front of its number, and the rule is one rule.
//
// A row in an Arabic page printed «kN·m 112.5» where it meant 112.5 kN·m. The
// fix is a widget, not a habit: every screen that prints a figure and its unit
// uses this one, so the order cannot be right on one tab and wrong on the next.

void main() {
  test('a cell is split into its figure and its unit', () {
    expect(MNumberUnit.split('112.5 kN·m'), ('112.5', 'kN·m'));
    expect(MNumberUnit.split('200 mm'), ('200', 'mm'));
    expect(MNumberUnit.split('0.54 MPa'), ('0.54', 'MPa'));
    expect(MNumberUnit.split('1,250 kN'), ('1,250', 'kN'));
  });

  test('a cell of words is not a number, and stays in the page direction', () {
    expect(MNumberUnit.split('مش محسوب'), isNull);
    expect(MNumberUnit.split('مفيش حد'), isNull);
  });

  test('a figure inside a sentence is isolated, digits first', () {
    final s = MNumberUnit.inText('الحد 188.6 kN·m على عمق 509 mm.');
    expect(s.contains('\u2066188.6 kN·m\u2069'), isTrue);
    expect(s.contains('\u2066509 mm\u2069'), isTrue);
    expect(s.startsWith('الحد '), isTrue);
  });

  testWidgets('the widget sets the run left to right, number then unit', (
    t,
  ) async {
    await t.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: MNumberUnit('112.5', unit: 'kN·m')),
      ),
    );
    final text = t.widget<Text>(find.byType(Text));
    expect(text.textDirection, TextDirection.ltr);
    expect(text.data!.indexOf('112.5'), lessThan(text.data!.indexOf('kN·m')));
  });
}
