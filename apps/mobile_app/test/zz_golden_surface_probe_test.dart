import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_surface.dart';

void main() {
  testWidgets('the pin is taken and released', (tester) async {
    goldenSurface(tester, size: const Size(360, 780));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('مرحبا'))),
    );
    expect(tester.view.physicalSize, const Size(360, 780));
  });

  testWidgets('and the next test starts clean', (tester) async {
    expect(debugDefaultTargetPlatformOverride, isNull);
  });
}
