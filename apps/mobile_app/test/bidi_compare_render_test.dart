@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/guide_steps.dart';

// The same sentence drawn twice: once as the guide data carries it, once with
// every Latin and numeric run isolated. The two are the evidence for the bidi
// fix, side by side at a size a reader would actually get.
const _line = 'qcu يساوي 0.16 في جذر قسمة fcu على 1.5، أو 0.12';

void main() {
  testWidgets('a mixed sentence, before and after the isolation', (t) async {
    t.view.physicalSize = const Size(720, 520);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    const style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: ['NotoSansArabic'],
      fontSize: 13,
      height: 1.6,
      color: Color(0xFF11161C),
    );
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BEFORE', style: TextStyle(fontSize: 10)),
                  Text(_line, style: style),
                  const SizedBox(height: 18),
                  const Text('AFTER', style: TextStyle(fontSize: 10)),
                  Text(isolateRuns(_line), style: style),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/x_bidi_compare.png'),
    );
  });
}
