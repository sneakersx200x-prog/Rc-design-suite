import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/design/drawing_ink.dart';

import 'full_project_fixture.dart';

// The hierarchy is one set of constants, not a number at each call site. A
// painter that writes 1.3 of its own is the next screen failing to inherit it,
// so the literals are counted and the count is only allowed to shrink.
void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  test('the classes are ordered, and the sheet ratio is met', () {
    // One authority: DrawingInk. A second table of the same weights is the
    // defect this test used to sit on top of.
    expect(DrawingInk.wFace, greaterThan(DrawingInk.wBar));
    expect(DrawingInk.wBar, greaterThan(DrawingInk.wLink));
    expect(DrawingInk.wLink, greaterThan(DrawingInk.wDim));
    // 1.00 : 0.70 : 0.375 on screen against 1.00 : 0.71 : 0.37 at plot scale.
    expect(DrawingInk.wBar / DrawingInk.wFace, closeTo(0.71, 0.06));
    expect(DrawingInk.wDim / DrawingInk.wFace, closeTo(0.37, 0.07));
  });

  test('the migrated painter has no weight literals left', () {
    final source = File('lib/design/beam_diagram_drawing.dart')
        .readAsStringSync();
    expect(
      RegExp(r'strokeWidth\s*[:=]\s*[0-9]').allMatches(source),
      isEmpty,
      reason:
          'a literal stroke width in a migrated painter is a weight that '
          'does not come from the constants',
    );
  });

  test('no painter adds a weight the constants do not define', () {
    // The baseline only shrinks: 101 numeric strokeWidth sites in lib/design
    // when the constants arrived. Each painter moved over lowers this number,
    // and a new literal fails here instead of reaching a drawing.
    const baseline = 101;
    final sites = <String>[];
    for (final f in Directory('lib/design').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      for (final m in RegExp(r'strokeWidth\s*[:=]\s*[0-9]').allMatches(s)) {
        sites.add('${f.path}: ${m.group(0)}');
      }
    }
    expect(
      sites.length,
      lessThanOrEqualTo(baseline),
      reason:
          'numeric stroke widths went up: ${sites.take(10).join(", ")}. '
          'Use kLineOutline, kLineReinforcement or kLineThin.',
    );
  });

  // The greyscale render is produced by the render harness, not here: toImage
  // inside a widget test hangs the fake-async zone on this SDK, and a test that
  // hangs is worse than no test. The harness writes /downloads/beam-grey.png and
  // the picture is what gets looked at; what lives here is the ordering and the
  // literal count, which are the two things a machine can settle.
}
