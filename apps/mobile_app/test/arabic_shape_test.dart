import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/report/arabic_shape.dart';

// The pdf writer draws left to right and does not join Arabic letters, so the
// shaping has to happen before layout. These hold the two properties that make
// a word readable: every letter is replaced by its contextual form, and the
// line comes out in visual order with numbers kept the right way round.
void main() {
  bool allPresentationForms(String s) {
    for (final c in s.runes) {
      if (c >= 0x0600 && c <= 0x06FF) return false;
    }
    return true;
  }

  test('every Arabic letter is replaced by a presentation form', () {
    final shaped = shapeArabic('فيلا زهراء المعادي');
    expect(shaped.runes.any((c) => c >= 0xFE70 && c <= 0xFEFC), isTrue);
    expect(allPresentationForms(shaped), isTrue);
  });

  test(
    'the first letter takes its initial form and the last its final form',
    () {
      final shaped = shapeArabic('فا');
      expect(shaped.runes.first, 0xFE8E);
      expect(shaped.runes.last, 0xFED3);
    },
  );

  test('lam followed by alef becomes the ligature', () {
    final shaped = shapeArabic('لا');
    expect(shaped.runes.single, 0xFEFB, reason: 'lam-alef isolated');
  });

  test('a number inside an Arabic line keeps its own order', () {
    final shaped = shapeArabic('بلاطة 175 مم');
    final text = String.fromCharCodes(
      shaped.runes.where((c) => c >= 0x30 && c <= 0x39),
    );
    expect(text, '175', reason: 'the digits must not be reversed');
  });

  test('text with no Arabic is left alone', () {
    expect(shapeArabic('Slab 175 mm'), 'Slab 175 mm');
  });
}
