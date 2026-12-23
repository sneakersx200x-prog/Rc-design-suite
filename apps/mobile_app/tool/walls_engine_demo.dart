import 'dart:convert';

import 'package:astruct/walls_engine.dart';

void main() {
  const input = WallInput(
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
  final steps = WallsEngine.run(input);
  final computed = steps.where((s) => s.computed).length;
  print(
    jsonEncode({
      'computed': computed,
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
    }),
  );
}
