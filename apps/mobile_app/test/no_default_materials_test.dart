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
  'lib/beam_design.dart fcu',
  'lib/beam_design.dart fy',
  'lib/column_engine.dart fcu',
  'lib/column_engine.dart fy',
  'lib/ld_code.dart fcu',
  'lib/ld_code.dart fy',
  'lib/ld_rule.dart fcu',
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
}
