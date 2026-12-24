import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/ownership.dart';

// His authorship rules are absolute: the text is exactly his, his name is the
// only one, and every surface that carries it carries it whole.

void main() {
  test('the notice is his text, character for character', () {
    // His line from his own workbook, not ours: honorific, family name and code.
    expect(
      Ownership.copyrightAr,
      'جميع الحقوق محفوظة © م. عبدالرحمن ممدوح خلف — كود: 52022085',
    );
    expect(Ownership.productLine, 'ASTRUCT · RC Design Suite');
    expect(
      Ownership.developedByAr,
      'تطوير وتنفيذ: عبدالرحمن ممدوح، المطور الوحيد',
    );
    expect(
      Ownership.developedByEn,
      'All Rights Reserved © Eng. Abdelrahman Mamdouh Khalaf — ID: 52022085',
    );
    expect(Ownership.plain, contains(Ownership.copyrightAr));
    expect(Ownership.plain, contains(Ownership.developedByEn));
  });

  test('a line on paper is one script, not two', () {
    // The sheet footer sets his Arabic line in the Arabic face and the Latin
    // line in the Latin one. In an Arabic build the Latin line came back as
    // Arabic and printed backwards, so the check is the script itself.
    final arabic = RegExp(r'[\u0600-\u06FF]');
    final latinLetter = RegExp(r'[A-Za-z]');
    expect(arabic.hasMatch(Ownership.developedByEnLatin), isFalse);
    expect(latinLetter.hasMatch(Ownership.developedByEnLatin), isTrue);
    // His own line: Arabic words, and the code at the end with only digits.
    expect(arabic.hasMatch(Ownership.copyrightAr), isTrue);
    expect(latinLetter.hasMatch(Ownership.copyrightAr), isFalse);
  });

  test('no other name appears as author or developer', () {
    // The notice names him and nobody else: one personal name, no second one.
    final text = Ownership.plain;
    expect('Abdelrahman Mamdouh'.allMatches(text).length, 1);
    expect('عبدالرحمن ممدوح'.allMatches(text).length, 2);
    expect(text.toLowerCase(), isNot(contains('instinct')));
    expect(text.toLowerCase(), isNot(contains('openai')));
  });

  testWidgets('the About surface shows all four lines, Arabic right to left', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();
    expect(find.text(Ownership.copyrightAr), findsOneWidget);
    expect(find.text(Ownership.productLine), findsOneWidget);
    expect(find.text(Ownership.developedByAr), findsOneWidget);
    expect(find.text(Ownership.developedByEn), findsOneWidget);
    // The Arabic lines are laid out right to left, not in the Latin direction.
    final dirs = tester
        .widgetList<Directionality>(find.byType(Directionality))
        .map((d) => d.textDirection)
        .toList();
    expect(
      dirs.where((d) => d == TextDirection.rtl).length,
      greaterThanOrEqualTo(2),
    );
  });
}
