import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/doc_l10n.dart';

void main() {
  test('probe', () {
    for (final s in [
      'Thickness required',
      'Design load w_u',
      'Sagging, short',
      'M+ short, code route',
    ]) {
      // ignore: avoid_print
      print('PROBE4 $s => ${docTrSentence('ar', s)}');
    }
  });
}
