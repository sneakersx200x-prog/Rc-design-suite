import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/number_input.dart';

// His keyboard is Arabic. Every number field has to read what that keyboard
// produces, or the field silently rejects him and the app looks broken.
void main() {
  test('Arabic-Indic digits read as numbers', () {
    expect(parseNumber('٤'), 4);
    expect(parseNumber('١٤٠'), 140);
    expect(parseNumber('٦٫٥'), 6.5);
    expect(parseNumber('۳.۲۰'), 3.20);
  });

  test('the separators an Arabic keyboard produces are understood', () {
    expect(parseNumber('١٬٢٥٠'), 1250);
    expect(parseNumber('1٬250'), 1250);
    expect(parseNumber('6,5'), 6.5);
    expect(parseNumber(' 3.1 '), 3.1);
    expect(parseNumber('5,000'), 5000);
    expect(parseNumber(''), isNull);
    expect(parseNumber(null), isNull);
    expect(parseNumber('abc'), isNull);
  });

  test('a list of spans splits on either script', () {
    expect(parseNumberList('٤ ٦٫٥ ٥٫٢٥'), [4, 6.5, 5.25]);
    expect(parseNumberList('5, 5, 5'), [5, 5, 5]);
    expect(parseNumberList('٥، ٦'), [5, 6]);
    expect(parseNumberList('4, 6.5, 5.25'), [4, 6.5, 5.25]);
    expect(parseNumberList('4, 0, 5'), [4, 5]);
  });
}
