import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

RibbedPanelDesign _panel(RibbedKind kind) => ribbedPanelDesign(
  dimensions: RibbedDimensions(
    kind: kind,
    ribSpacingMm: 500,
    ribWidthMm: 120,
    toppingMm: 70,
    depthMm: 300,
  ),
  shortSpanM: 5,
  longSpanM: 7,
  wuKnm2: 12,
  liveLoadKnm2: 3,
  flangeComplete: true,
  toppingMm: 70,
  coverMm: 25,
  barMm: 12,
  fcu: 30,
  fy: 400,
  oneWay: false,
  bearingMm: 200,
);

void main() {
  test('ribbed baseline', () {
    for (final kind in [RibbedKind.ribbed, RibbedKind.waffle]) {
      final d = _panel(kind);
      print('== $kind refused=${d.refused} limits=${d.limitFailures.length}');
      print('moment short=${d.moments?.mShortKNmPerM}');
      print('rib as=${d.rib?.asRequiredMm2} moment=${d.rib?.momentPerRibKNm}');
      print('topping present=${d.topping != null}');
      print('transverse count=${d.transverse?.count}');
      print(
        'spacingLimit=${d.dimensions.spacingLimitMm} '
        'widthFloor=${d.dimensions.widthFloorMm} '
        'toppingFloor=${d.dimensions.toppingFloorMm}',
      );
    }
  });
}
