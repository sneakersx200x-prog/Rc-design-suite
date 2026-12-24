import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/guide_numbers.dart';
import 'package:astruct/beam_guide.dart';
import 'package:astruct/column_guide.dart';
import 'package:astruct/footing_guide.dart';
import 'package:astruct/guide_steps.dart';
import 'package:astruct/slab_guide.dart';
import 'package:astruct/wall_guide.dart';

import 'app_frame.dart';

// A step's numbers are data now, not sentences inside the check line. The card
// has to read them, and a refused number has to look refused: a number the app
// does not produce is a gap to see, not a blank somebody fills with a guess.
void main() {
  const step = GuideStepData(
    n: '٣',
    title: 'الحد الأدنى للحديد',
    check: 'A_s,min من النسبة',
    clauses: ['٦-٥-٢-٢-١ · ص.٦-٦١'],
    status: GuideStatus.inApp,
    numbers: [
      GuideNumber(
        '٠٫٥٠٪',
        'الحد الأدنى الكلي من A_creq',
        '٦-٥-٢-٢-١',
        '٦-٦١',
        NumberKind.printed,
        'code',
        '203-2025 sha256:3220013',
      ),
      GuideNumber(
        '—',
        'معامل التوزيع على العرض',
        '٦-٥-٢-٢-٢',
        '٦-٦٢',
        NumberKind.refused,
        'code',
        '203-2025 sha256:3220013',
      ),
    ],
  );

  testWidgets('the card prints each number with its clause and page', (
    tester,
  ) async {
    await tester.pumpWidget(appFrame(const GuideStepCard(step: step)));
    await tester.pumpAndSettle();

    expect(find.text('٠٫٥٠٪'), findsOneWidget);
    expect(find.textContaining('الحد الأدنى الكلي من A_creq'), findsOneWidget);
    // The clause and page travel with the number, not only with the step.
    expect(find.textContaining('ص.٦-٦١'), findsWidgets);
    // A refused number is on the card too, and is not hidden.
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('معامل التوزيع على العرض'), findsOneWidget);
    // The refused number says so in a word, not only in the review colour.
    expect(find.textContaining('مرفوض'), findsOneWidget);
  });

  test('how many steps carry numbers, printed and pinned', () {
    // An empty list is indistinguishable from "not filled in yet", so the count
    // has to be visible. Today it is zero, and this test says so out loud
    // rather than letting a green run imply the numbers reached a screen.
    final steps = <Object>[
      ...beamGuideSteps,
      ...columnGuideSteps,
      ...footingGuideSteps,
      ...slabGuideSteps,
      ...wallGuideSteps,
    ];
    final withNumbers = steps
        .where((s) => (s as dynamic).numbers.isNotEmpty)
        .length;
    // ignore: avoid_print
    print('steps carrying numbers: $withNumbers of ${steps.length}');
    // The pinned value moves only when the generator's --numbers flag is turned
    // on and the data is filled in; it can never be raised by adding a step.
    expect(
      withNumbers,
      0,
      reason: 'if this moved, record the new fraction here',
    );
    expect(steps.length, greaterThan(60));
  });

  test('a step with no numbers carries an empty list, not null', () {
    const bare = GuideStepData(
      n: '١',
      title: 't',
      check: 'c',
      clauses: [],
      status: GuideStatus.inApp,
    );
    expect(bare.numbers, isEmpty);
    // And the six kinds a source can have are unchanged by this: a number's
    // kind is about the value, a source's kind is about the row.
    expect(NumberKind.values.length, 3);
  });
}
