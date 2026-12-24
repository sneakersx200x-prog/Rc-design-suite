import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// An English key with Arabic inside it is worse than a missing translation,
// because it looks translated. The dictionary guard passes on it - the key
// exists and the value exists - so it needs its own check.
//
// The exception list is meant to stay short and to carry a reason. A proper
// noun, a term the user's own sheet prints, or a symbol that has no Latin form
// belongs there; a sentence does not.
const exceptions = <String>{
  // The Arabic percent sign in a formatted number: the screen is already
  // Arabic there and the sign is part of the figure, not of a sentence.
  '\u066a',
};

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  test('no English key carries Arabic letters', () {
    final offenders = <String>[];
    for (final f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      for (final pattern in [
        r"tr\(\s*'((?:[^'\\]|\\.)*)'",
        r"trf\(\s*'((?:[^'\\]|\\.)*)'",
      ]) {
        for (final m in RegExp(pattern).allMatches(text)) {
          final key = m.group(1)!;
          if (!_arabic.hasMatch(key)) continue;
          final stripped = exceptions.fold<String>(
            key,
            (s, e) => s.replaceAll(e, ''),
          );
          if (!_arabic.hasMatch(stripped)) continue;
          final line = text.substring(0, m.start).split('\n').length;
          offenders.add(
            '${f.path}:$line  ${key.substring(0, key.length.clamp(0, 60))}',
          );
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these keys are English with Arabic inside them, so the screen shows a '
          'half-translated sentence and the dictionary guard cannot see it:\n'
          '${offenders.join('\n')}',
    );
  });
}
