import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/guide_steps.dart';

// A guide sentence is Arabic with laws inside it. The layout engine reorders a
// Latin or numeric run that sits in a right-to-left paragraph, so the sentence
// prints something nobody wrote while still reading as correct. Every run is
// isolated as its own left-to-right span.
void main() {
  test('a pure Arabic line is left alone', () {
    const s = 'الغطاء الأدنى من جدول التعرض';
    expect(isolateRuns(s), s);
  });

  test('a pure Latin line is left alone', () {
    const s = 'q_cu = 0.12 sqrt(f_cu / gamma_c)';
    expect(isolateRuns(s), s);
  });

  test('the Latin and numeric runs inside an Arabic sentence are isolated', () {
    const s = 'qcu يساوي 0.16 في جذر قسمة fcu على 1.5، أو 0.12';
    final out = isolateRuns(s);
    // Every Latin or numeric run is wrapped in U+202D ... U+202C.
    expect(out, contains('\u202D0.16\u202C'));
    expect(out, contains('\u202Dfcu\u202C'));
    expect(out, contains('\u202D1.5\u202C'));
    expect(out, contains('\u202D0.12\u202C'));
    // The Arabic words keep their order and their letters.
    expect(out.replaceAll(RegExp('[\u202D\u202C]'), ''), s);
  });

  test('Arabic-Indic numbers are isolated too, as they were before', () {
    const s = 'البند ٤-٢٥-١-١٢ ص ٤-٢٣';
    final out = isolateRuns(s);
    expect(out, contains('\u202D٤-٢٥-١-١٢\u202C'));
    expect(out, contains('\u202D٤-٢٣\u202C'));
  });

  test('a run holding a law keeps its own order inside the sentence', () {
    const s = 'الحد 0.4/fy أو 0.15٪';
    final out = isolateRuns(s);
    final isolated = RegExp('\u202D(.*?)\u202C')
        .allMatches(out)
        .map((m) => m[1]);
    expect(isolated, contains('0.4/fy'));
  });
}
