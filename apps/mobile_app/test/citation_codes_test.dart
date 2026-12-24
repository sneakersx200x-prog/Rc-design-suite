import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/citation_codes.dart';

void main() {
  test('a file that cites wind clauses labels the project 201', () {
    expect(kCitationCodes['lib/wind_engine.dart'], '201');
    expect(citationCodeLabel(['lib/wind_engine.dart']), 'ECP 201');
  });
  test('a project that cites both books names both', () {
    expect(
      citationCodeLabel(['lib/wind_engine.dart', 'lib/aggregate_engine.dart']),
      'ECP 201 + ECP 203',
    );
  });
  test('nothing known falls back to the concrete book, not to a blank', () {
    expect(citationCodeLabel(const []), 'ECP 203/2025');
  });
}
