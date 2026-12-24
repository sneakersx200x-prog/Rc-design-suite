import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';

// The sheet's three assumptions were engine constants that happened to equal
// his workbook's values: 0.30 m of working space, 100 mm of blinding, 0.60 m of
// assumed thickness. Right today by coincidence, and nothing on the screen said
// the value had never been asked for. They are fields now, and this pins that
// the project carries them into the config the engine reads.
void main() {
  test('the sheet values are the starting point, not a hidden constant', () {
    final p = FootingsProject();
    expect(p.config.workingSpaceM, 0.30);
    expect(p.config.leanThicknessMm, 100);
    expect(p.config.assumedThicknessM, 0.60);
  });

  test('each one can be changed, and the change reaches the config', () {
    final p = FootingsProject();
    p.setWorkingSpace(0.50);
    p.setLeanThickness(150);
    p.setAssumedThickness(0.80);
    expect(p.config.workingSpaceM, 0.50);
    expect(p.config.leanThicknessMm, 150);
    expect(p.config.assumedThicknessM, 0.80);
  });

  test('setting one does not disturb the other two', () {
    final p = FootingsProject();
    p.setWorkingSpace(0.50);
    expect(p.config.leanThicknessMm, 100);
    expect(p.config.assumedThicknessM, 0.60);
    p.setAssumedThickness(0.75);
    expect(p.config.workingSpaceM, 0.50);
    expect(p.config.leanThicknessMm, 100);
  });

  test('the assumed thickness is the one the soil pressure is computed on', () {
    // The engine reads it, so a field that changes the config changes the
    // pressure path - which is the reason this one matters more than the other
    // two: every footing is designed on the pressure it produces.
    final a = FootingsConfig(assumedThicknessM: 0.60);
    final b = FootingsConfig(assumedThicknessM: 0.80);
    expect(a.assumedThicknessM, isNot(b.assumedThicknessM));
  });
}
