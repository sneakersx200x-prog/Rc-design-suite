// The walls' demo config, for tests only.
//
// It used to live in the walls screen and was the default of five production
// call sites: a wall designed on the app's own 30/400 rather than the project's.
// The screens now take their config from the project and refuse when it has
// none, so the demo belongs to the tests that need a fixed building.

import 'package:astruct/wall_engine.dart';

import 'wall_fixture.dart';

const WallConfig demoWallConfig = WallConfig(
  fcu: 30,
  fy: 400,
  fcd: 15,
  dc: 16,
  dcs: 8,
  ka: 0.8,
  cbd: 0.85,
  cover: 25,
);
