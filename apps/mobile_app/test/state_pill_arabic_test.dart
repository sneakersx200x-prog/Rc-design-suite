import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/element_status.dart';

/// Every word the state pill can say is Arabic in an Arabic app.
///
/// The pill in the app bar is one vocabulary with six states, and two of them
/// had no Arabic entry: an Arabic screen printed "PARTIAL" and "NO ELEMENTS" in
/// Latin capitals beside a title that read «الركام». A word that is missing
/// from the dictionary is not a translation that reads badly, it is the English
/// showing through, which reads as an unfinished build.
final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  setUp(() => AppState.instance.setLanguage('ar'));
  tearDown(() => AppState.instance.setLanguage('en'));

  test('every state of the pill reads Arabic in an Arabic app', () {
    for (final s in ElementStatus.values) {
      final label = s.label();
      expect(
        _arabic.hasMatch(label),
        isTrue,
        reason: 'ElementStatus.${s.name} prints "$label" in Arabic',
      );
      expect(
        label,
        isNot(s.en),
        reason: 'ElementStatus.${s.name} has no dictionary entry',
      );
    }
  });
}
