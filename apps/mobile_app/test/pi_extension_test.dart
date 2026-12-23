import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/pi_extension.dart';

// The two rows are his beam sheet's FJ8 and FK8, on his own beam 8 of b498:
// d = 438.5 mm (AO8), d_b = 16 mm, available 1250 mm on FJ8 and 459 mm on FK8,
// and his sheet's printed requirement is 452 mm on both.
void main() {
  test('FJ8 on b498: his 452 mm becomes 439 mm under the clause', () {
    const row = PiExtension(availableMm: 1250, dMm: 438.5, barMm: 16);
    expect(row.requiredSheetMm, closeTo(451.55, 0.01));
    expect(row.requiredSheetMm.round(), 452, reason: 'what his cell prints');
    expect(row.requiredCodeMm, closeTo(438.5, 0.01));
    expect(row.requiredCodeMm.round(), 439);
    expect(row.verdict, PiVerdict.ok);
    expect(row.sheetMinusCodeMm, closeTo(13.05, 0.01));
  });

  test(
    'FK8 on b498: 459 mm clears 439, so it moves from 7 mm of margin to 20',
    () {
      const row = PiExtension(availableMm: 459, dMm: 438.5, barMm: 16);
      expect(row.requiredCodeMm.round(), 439);
      expect(row.verdict, PiVerdict.ok);
      final marginSheet = 459 - row.requiredSheetMm;
      final marginCode = 459 - row.requiredCodeMm;
      expect(marginSheet, closeTo(7.45, 0.01));
      expect(marginCode, closeTo(20.5, 0.01));
    },
  );

  test('the diameter is the one the design selected, not a constant', () {
    // A shallow section is where the diameter term decides: 10d_b overtakes
    // 0.7d once d_b passes 0.07d.
    const sixteen = PiExtension(availableMm: 400, dMm: 300, barMm: 16);
    const twentyFive = PiExtension(availableMm: 400, dMm: 300, barMm: 25);
    expect(sixteen.requiredCodeMm, closeTo(300, 0.01));
    expect(twentyFive.requiredCodeMm, closeTo(0.3 * 300 + 250, 0.01));
    expect(twentyFive.requiredCodeMm, greaterThan(sixteen.requiredCodeMm));
    expect(twentyFive.verdict, PiVerdict.ok);
    expect(
      const PiExtension(availableMm: 330, dMm: 300, barMm: 25).verdict,
      PiVerdict.fail,
      reason: '330 clears the 16 mm requirement and not the 25 mm one',
    );
  });

  test('the row carries the cell, the numbers and the clause', () {
    const row = PiExtension(availableMm: 459, dMm: 438.5, barMm: 16);
    final text = row.rowText(cell: 'FK8');
    expect(text, contains('FK8'));
    expect(text, contains('459 mm'));
    expect(text, contains('439 mm'));
    expect(text, contains('4-2-5-3-2-a'));
    expect(text, contains('4-56'));
    expect(text, contains('third is not legible'));
  });

  test('a shorter bar than the clause needs fails, and says so', () {
    const row = PiExtension(availableMm: 300, dMm: 438.5, barMm: 16);
    expect(row.verdict, PiVerdict.fail);
    expect(row.verdictText, 'FAIL');
    expect(row.rowText(cell: 'FJ8'), contains('< 439 mm'));
  });
}
