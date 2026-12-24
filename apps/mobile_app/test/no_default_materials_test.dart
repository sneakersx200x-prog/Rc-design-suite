// The guard: no engine may take a grade or a soil pressure with a literal
// default.
//
// The same defect was found in three modules in one night - the cap's C30/400,
// the combined footing's 200 kPa, the footing's 250 kPa before them - and each
// one was invisible for the same reason: a default and a real value look
// identical at the point of use. This test reads the constructors instead, so
// the fourth one cannot be written without failing here.
//
// A code coefficient is not in the list and must not be: gamma_c 1.5, the beta
// factors, the 40 and 50 phi of cl. 4-2-5-1 are the code, and the code is
// allowed a constant. What is not allowed is a constant standing where the
// project's value belongs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The field names that belong to the project or to the soil report.
const Set<String> projectOwned = {
  'fcu',
  'fy',
  'qAllow',
  'qAll',
  'qAllKnm2',
  'qAllKpa',
  'bearingKpa',
  'allowableBearingKpa',
};

/// The sites that already carried one when the guard was written, with what
/// each is. A ratchet, not an amnesty: the list may only shrink, and a new
/// default anywhere else fails the test.
///
/// beams, columns, the two development-length helpers and the portal frame all
/// default the two grades; the stair's f_y is the same shape. None of them is
/// fixed yet - they are the next three modules of this job - and naming them
/// here is what stops a fourth appearing while they wait.
const Set<String> knownDefaults = {
  'lib/portal_frame_engine.dart fcu',
  'lib/portal_frame_engine.dart fy',
  'lib/stair_engine.dart fy',
  // Not a grade: a soil layer's entered pressure, where 0 is the engine's own
  // word for «not entered» and the screen refuses on it.
  'lib/geotech_engine.dart qAllKpa',
  // Not grades either: fy in these two is the vertical force on a joint.
  'lib/frame3d.dart fy',
  'lib/frame_solver.dart fy',
};

/// Call sites that still stand in a number for a grade the project has not
/// entered, by file and by the line itself.
///
/// The constructor ratchet above cannot see these: `materials.fcu ?? 30` on a
/// call site is a default that no constructor ever held, which is exactly how
/// the three column screens kept their fallbacks for weeks with that test
/// green. A guard that only watches constructors is present, green, and not
/// looking where the defect lives.
///
/// This list only shrinks. Every module that lands takes its own lines off it
/// and lowers [knownCallSiteDefaultCount]; adding a line here is the thing the
/// test exists to prevent.
const List<String> knownCallSiteDefaults = [
  // The stair module's screen and its engine's own JSON read.
  'lib/bar_schedules_screen.dart  fcu: materials.fcu ?? 30,',
  'lib/bar_schedules_screen.dart  fcu: materials.fcu ?? 30,',
  'lib/bar_schedules_screen.dart  fy: materials.fy ?? 400,',
  'lib/bar_schedules_screen.dart  fy: materials.fy ?? 400,',
  "lib/stair_engine.dart  fy: (j['fy'] as num?)?.toDouble() ?? 400,",
  // The slab module's screen.
  'lib/slabs_screen.dart  fcu: s.fcu ?? 30,',
  'lib/slabs_screen.dart  fy: s.fy ?? 400,',
  // The layout screen's steel partial factor, on a steel grade it does not
  // hold. Not this module's line, but the same shape.
  'lib/layout_screen.dart  (0.40 + (s.input.fyMpa ?? 420) / 700).toStringAsFixed(3),',
];

/// The count above, as a number that may only go down.
const int knownCallSiteDefaultCount = 8;

void main() {
  test('no engine constructor defaults a grade or a bearing pressure', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      // Every `this.<name> = <literal>` inside a constructor parameter list.
      for (final m in RegExp(
        r'this\.(\w+)\s*=\s*(-?[0-9][0-9.]*|const\s+\w+)',
      ).allMatches(src)) {
        final name = m.group(1)!;
        if (!projectOwned.contains(name)) continue;
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        final key = '${f.path} $name';
        if (knownDefaults.contains(key)) continue;
        offenders.add('${f.path}:$line  this.$name = ${m.group(2)}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'A grade or a bearing pressure was given a literal default. The '
          'project holds these or the design refuses; a default here is a '
          'design for another building that prints a plausible number.\n'
          '${offenders.join('\n')}',
    );
  });

  test('no layer is given a unit weight nobody entered', () {
    // gamma is the same defect as a grade: it feeds the vertical stress, and
    // 18 kN/m3 for ground nobody weighed makes the skin and the toe look like
    // a result. Zero is the word for «not entered», and the engine flags it.
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final line in f.readAsLinesSync()) {
        if (!line.contains('gammaKnm3')) continue;
        final ctor = RegExp(r'this\.gammaKnm3\s*=\s*(\d+(?:\.\d+)?)')
            .firstMatch(line);
        final call = RegExp(r'gammaKnm3:\s*(\d+(?:\.\d+)?)').firstMatch(line);
        final m = ctor ?? call;
        if (m == null) continue;
        if (double.parse(m.group(1)!) == 0) continue;
        offenders.add('${f.path}  ${line.trim()}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'A unit weight was given a number the project does not hold. A '
          'layer without gamma is flagged by the engine; a literal here is a '
          'weight for soil nobody weighed.\n${offenders.join('\n')}',
    );
  });

  test('no call site stands in a number for a grade the project has not entered', () {
    // A grade followed by `?? <non-zero>`: a plausible number for another
    // building. `?? 0` is not one of these - zero is the engine's own word for
    // «not entered», and the screens refuse on it.
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final line in f.readAsLinesSync()) {
        if (!line.contains('??')) continue;
        if (!line.contains('fcu') && !line.contains('fy')) continue;
        final m = RegExp(r'\?\?\s*(\d+(?:\.\d+)?)').firstMatch(line);
        if (m == null || double.parse(m.group(1)!) == 0) continue;
        offenders.add(
          '${f.path}  ${line.trim().replaceAll(RegExp(r'\s+'), ' ')}',
        );
      }
    }
    offenders.sort();
    final known = [...knownCallSiteDefaults]..sort();
    expect(
      knownCallSiteDefaults.length,
      lessThanOrEqualTo(knownCallSiteDefaultCount),
      reason:
          'The call-site allow-list grew. It may only shrink: a new '
          '`?? 30` on a grade is the defect this test exists to catch.',
    );
    expect(
      offenders,
      known,
      reason:
          'A call site stands in a number for a grade the project has not '
          'entered. The project holds the grade or the design refuses; a '
          'fallback here prints a plausible number for another building.\n'
          'New: ${offenders.where((o) => !known.contains(o)).join('\n')}\n'
          'Gone (take it off the list and lower the count): '
          '${known.where((k) => !offenders.contains(k)).join('\n')}',
    );
  });

  test('every ColumnsConfig is built with the grades it designs on', () {
    // The same miss three times: the report set, the DXF set and the building
    // frame each built a ColumnsConfig without the project's grades, the
    // design refused, and the caller fell back to a placeholder section that
    // looked like a design. The constructor cannot catch this - it takes the
    // grades as optional - so the call sites are read here.
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      var i = src.indexOf('ColumnsConfig(');
      while (i >= 0) {
        final line = '\n'.allMatches(src.substring(0, i)).length + 1;
        // The declaration itself is not a call site, and neither is a default
        // parameter value: `ColumnsConfig config = const ColumnsConfig()` is
        // the signature saying «the caller supplies one».
        final before = src.substring(i < 60 ? 0 : i - 60, i);
        final isDeclaration = before.contains('class ');
        final trimmed = before.trimRight();
        // A parameter default is `... = const ColumnsConfig()`; an assignment
        // `final config = ColumnsConfig(` is a call and is judged.
        final isDefaultValue = trimmed.endsWith('= const');
        if (!isDeclaration && !isDefaultValue) {
          // The argument list, by matching parens: a config spans lines.
          var depth = 0;
          var end = i + 'ColumnsConfig'.length;
          for (var k = i + 'ColumnsConfig'.length; k < src.length; k++) {
            if (src[k] == '(') depth++;
            if (src[k] == ')') {
              depth--;
              if (depth == 0) {
                end = k;
                break;
              }
            }
          }
          final args = src.substring(i, end);
          // The brace checklist is not a design: its config carries the four
          // answers about the wall and nothing that is designed.
          final isBraceChecklist = args.contains('brace');
          if (!isBraceChecklist &&
              (!args.contains('fcu:') || !args.contains('fy:'))) {
            offenders.add('${f.path}:$line');
          }
        }
        i = src.indexOf('ColumnsConfig(', i + 1);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'A ColumnsConfig was built without the two grades. The column '
          'design refuses without them and the caller falls back to a '
          'placeholder section - the defect that reached the report set, the '
          'DXF set and the building frame.\n${offenders.join('\n')}',
    );
  });
}
