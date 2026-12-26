// A `TextStyle(fontFamily: ...)` built from scratch paints every Arabic glyph
// twice, a sub-pixel apart: a paragraph reads as two paragraphs on top of each
// other. The same family list carried by the theme's own style draws it once.
// Measured side by side at device pixel ratios 1, 2 and 3, at sizes 10.5, 14
// and 16, at weights w400 and w500, and with the fallback both present and
// absent - see docs/arabic-double-paint.md.
//
// The guard is a baseline, not a wall: the app has hundreds of these sites and
// they belong to the files that own them, not to whoever noticed first. A new
// one turns this red, which is the point - the way to write type in this app is
// `Theme.of(context).textTheme.bodyMedium!.copyWith(...)`, and the baseline
// only ever gets smaller.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The line numbers of every `TextStyle(` in [src] that sets `fontFamily`
/// itself instead of inheriting it from a theme style.
List<int> fromScratchSites(String src) {
  final sites = <int>[];
  final pattern = RegExp(r'TextStyle\(');
  for (final m in pattern.allMatches(src)) {
    var i = m.end;
    var depth = 1;
    while (i < src.length && depth > 0) {
      if (src[i] == '(') depth++;
      if (src[i] == ')') depth--;
      i++;
    }
    final block = src.substring(m.start, i);
    if (block.contains('fontFamily:') && !block.contains('copyWith')) {
      sites.add('\n'.allMatches(src.substring(0, m.start)).length + 1);
    }
  }
  return sites;
}

/// The one file that may name the family: it is where the theme's own font is
/// defined. Excluded by name, not by a number in the baseline, so a style built
/// from scratch anywhere inside it is still caught.
const _mayNameTheFamily = <String>{'lib/design/system/tokens.dart'};

void main() {
  test('no new TextStyle is built from scratch with its own fontFamily', () {
    final baseline = <String, int>{};
    for (final line in File('tool/textstyle-from-scratch-baseline.txt')
        .readAsLinesSync()) {
      if (line.trim().isEmpty || line.trim().startsWith('#')) continue;
      final parts = line.trim().split(RegExp(r'\s+'));
      baseline[parts.first] = int.parse(parts.last);
    }
    expect(baseline, isNotEmpty, reason: 'the baseline file is missing');

    final found = <String, int>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (_mayNameTheFamily.contains(f.path)) continue;
      final n = fromScratchSites(f.readAsStringSync()).length;
      if (n > 0) found[f.path] = n;
    }

    final grew = <String>[];
    for (final entry in found.entries) {
      final was = baseline[entry.key] ?? 0;
      if (entry.value > was) {
        grew.add('${entry.key}: ${entry.value} now, $was in the baseline');
      }
    }
    expect(
      grew,
      isEmpty,
      reason: 'These files build a TextStyle from scratch with its own '
          'fontFamily, which draws Arabic twice. Use the theme\'s style and '
          'copyWith instead of constructing one:\n${grew.join('\n')}',
    );

    // And the other direction: a site fixed stays fixed. A baseline that keeps
    // its old numbers after the code shrank is a baseline nobody maintains.
    final stale = <String>[];
    for (final entry in baseline.entries) {
      final now = found[entry.key] ?? 0;
      if (now < entry.value) {
        stale.add('${entry.key}: ${entry.value} in the baseline, $now now');
      }
    }
    expect(
      stale,
      isEmpty,
      reason: 'The baseline is behind the code. Lower these counts:\n'
          '${stale.join('\n')}',
    );

    // Printed, not failed: these sites name the family from a variable, so the
    // theme cannot supply it. It is a debt, and the count is the size of it -
    // when the variable becomes a constant, the line leaves the baseline.
    final debt = found.entries
        .where((e) => e.value > 0)
        .map((e) => '${e.key}: ${e.value}')
        .toList();
    // ignore: avoid_print
    print('text styles that still name their own family: ${debt.length} files, '
        '${found.values.fold<int>(0, (a, b) => a + b)} sites - ${debt.join(', ')}');
  });
}
