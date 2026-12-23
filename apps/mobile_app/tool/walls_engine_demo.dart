import 'dart:convert';

import '../lib/walls_engine.dart';

Map<String, dynamic> dump(List<StepValue> steps) => {
  'computed': steps.where((s) => s.computed).length,
  'total': steps.length,
  'steps': [
    for (final s in steps)
      {
        'key': s.key,
        'computed': s.computed,
        'value': s.value,
        'basis': s.basis?.name,
        'reason': s.reason,
      },
  ],
};

void main() {
  const base = WallInput(
    t: 200,
    hw: 3000,
    lw: 4000,
    lf: 4000,
    braced: true,
    support: Support.multiple,
    n: 300,
    m: 15,
    rho: 0.5,
    fcu: 25,
    fy: 360,
  );
  // The same wall with the three optional inputs filled: proves ١٢ and ١٣ and
  // ١٤ run, and gives the numbers the guide will show once the app has them.
  const full = WallInput(
    t: 200,
    hw: 3000,
    lw: 4000,
    lf: 4000,
    braced: true,
    support: Support.multiple,
    n: 300,
    m: 15,
    rho: 0.5,
    fcu: 25,
    fy: 360,
    qU: 300,
    exposureClass: 2,
    fireMin: 120,
  );
  // A wall that fails the simplified gate and is slender: t 150, H 3600,
  // Lf 8000, so k = 1.0, lambda = 24. It takes the general route.
  const slenderWall = WallInput(
    t: 150,
    hw: 3600,
    lw: 4000,
    lf: 8000,
    braced: true,
    support: Support.multiple,
    n: 300,
    m: 15,
    rho: 0.5,
    fcu: 25,
    fy: 360,
  );
  final baseOut = dump(WallsEngine.run(base));
  final probe = dump(WallsEngine.run(full));
  final slenderOut = dump(WallsEngine.run(slenderWall));
  print(jsonEncode({...baseOut, 'probe': probe, 'slender': slenderOut}));
}
