// The starter pile cap, for tests only.
//
// It used to be a factory on PileCapInput with 30/400 written into it, so a cap
// designed from it carried the app's grades rather than a project's. The engine
// takes its grades from the caller now, and a fixed cap belongs to the tests
// that need one.

import 'package:astruct/pile_cap_engine.dart';

/// 5200 square, 1500 thick, nine piles, on the grades the tests name.
PileCapInput samplePileCapInput({double fcu = 30, double fy = 400}) =>
    PileCapInput(fcu: fcu, fy: fy, maxAggregateMm: 20);
