@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/pi_extension_rows.dart';
import 'package:astruct/pi_extension.dart';

import 'app_frame.dart';

// His beam 8 of b498, the case his sheet prints: d = 438.5 mm (AO8), d_b = 16
// mm, and the lengths his cells carry, 1250 mm on FJ8 and 459 mm on FK8.
const _fj8 = PiExtension(availableMm: 1250, dMm: 438.5, barMm: 16);
const _fk8 = PiExtension(availableMm: 459, dMm: 438.5, barMm: 16);

Widget _page({required String label, required PiRule rule}) {
  return Scaffold(
    backgroundColor: const Color(0xFF0E141B),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Color(0xFF7E8B98),
              ),
            ),
            const SizedBox(height: 8),
            PiExtensionRows(fj8: _fj8, fk8: _fk8, rule: rule),
            const Spacer(),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('anchorage past P.I., before: his sheet factor', (tester) async {
    tester.view.physicalSize = const Size(1080, 1400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        _page(label: 'BEFORE  \u00B7  HIS SHEET\'S FACTOR', rule: PiRule.sheet),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/x_pi_before.png'),
    );
  });

  testWidgets('anchorage past P.I., after: the clause', (tester) async {
    tester.view.physicalSize = const Size(1080, 1400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(_page(label: 'AFTER  \u00B7  THE CLAUSE', rule: PiRule.clause)),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/x_pi_after.png'),
    );
  });
}
