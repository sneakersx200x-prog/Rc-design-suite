import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';

import 'app_frame.dart';

// One thickness, one key.
//
// The slab screen wrote its thickness to `slab/thickness` while the loads, the
// beams, the columns, the footings and the load chain all read
// `model/slabThicknessM`. A slab typed at 160 was designed at 160 and every
// element under it was designed on 140, and the only visible sign was a design
// load that did not move. That is what "the modules are not connected" looks
// like from the outside: a number he typed that nothing else can see.
//
// The engine-level half of this is already pinned in load_chain_thickness_test:
// a 160 mm slab gives 13.553 kN/m2 and 40.5594 kN/m on the beam line. This file
// holds the app-level half: that the field he types in writes the key those
// engines read, and that a project saved under the old key opens on the number
// he typed rather than on the model's 140.
void main() {
  setUp(() {
    // A project of his own numbers. The loads are his, so the design load is
    // the sheet's 12.853 until a thickness moves it.
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('slab thickness one key');
    enterLoads();
  });

  test('the thickness he types on the slab screen moves the design load', () {
    expect(AppState.instance.loads.factoredKnm2, closeTo(12.853, 0.001));

    AppState.instance.setSlabThicknessMm(160);

    // 20 mm of concrete at 25 kN/m3 is 0.500 kN/m2 of dead, and 1.4 of it is
    // 0.700: 12.853 + 0.700 = 13.553, the number the chain's own test pins for
    // a 160 mm slab.
    expect(AppState.instance.loads.factoredKnm2, closeTo(13.553, 0.001));
    expect(AppState.instance.model.designLoadKnm2, closeTo(13.553, 0.001));
    expect(AppState.instance.slabThicknessMmEntered, closeTo(160, 1e-9));
    // The slab's own design reads the same number as the loads under it.
    expect(slabSettingsFromAppState().thicknessMm, closeTo(160, 1e-9));
  });

  test('a project saved under the old key opens on what he typed', () {
    final p = AppState.instance.project!;
    // The build before this one wrote the slab screen's field here, and the
    // model's own key stayed at the 140 a project is created with.
    p.setValue('slab', 'thickness', 160);
    p.setValue('model', 'slabThicknessM', 0.14);

    AppState.instance.migrateSlabThickness();

    expect(AppState.instance.slabThicknessMmEntered, closeTo(160, 1e-9));
    expect(p.modules['slab']?['thickness'], isNull);
    expect(AppState.instance.loads.factoredKnm2, closeTo(13.553, 0.001));
  });

  test('an emptied field leaves no thickness, not the app 140', () {
    AppState.instance.setSlabThicknessMm(160);
    AppState.instance.setSlabThicknessMm(null);

    expect(AppState.instance.slabThicknessMmEntered, isNull);
    expect(slabSettingsFromAppState().thicknessMm, isNull);
  });
}
