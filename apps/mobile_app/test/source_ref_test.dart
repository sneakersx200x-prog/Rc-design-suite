// One type for where a number came from, and one line that prints it.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/source_ref.dart';

void main() {
  const code = SourceRef.code('Eq 3-15', page: '3-5');
  const unverified = SourceRef.codeUnverified('cl 6-3-1-8');
  const beheiry = SourceRef.book(
    BookSource.elBeheiry,
    part: 'part 2',
    page: '88',
  );
  const leithy = SourceRef.book(BookSource.elLeithy, page: '41');
  const cell = SourceRef.workbook('Beams!DC8');
  const office = SourceRef.office('25 mm minimum bar spacing');
  const method = SourceRef.method('the unit-load theorem');
  const unaccounted = SourceRef.unaccounted('nothing said');

  test('the four kinds are told apart by badge, by label and by colour', () {
    final badges = {
      code.badge,
      unverified.badge,
      beheiry.badge,
      cell.badge,
      office.badge,
      method.badge,
      unaccounted.badge,
    };
    expect(badges, hasLength(7), reason: 'no two kinds share a badge');

    const p = SheetPalette.dark;
    final colours = {
      code.colour(p),
      unverified.colour(p),
      beheiry.colour(p),
      cell.colour(p),
      office.colour(p),
      method.colour(p),
      unaccounted.colour(p),
    };
    expect(colours, hasLength(7), reason: 'no two kinds share a colour');
  });

  test(
    'a clause read off the print carries the code, the clause and the page',
    () {
      expect(code.label, 'ECP 203-2025 Eq 3-15, p. 3-5');
      expect(code.isPrintedCode, isTrue);
      expect(code.isOfficeValue, isFalse);
    },
  );

  test('a clause nobody has checked against the print says so', () {
    expect(unverified.label, contains('not yet checked against the print'));
    expect(
      unverified.isPrintedCode,
      isFalse,
      reason: 'it looks like a clause and is not one yet',
    );
  });

  test('the books are named the way he names them', () {
    expect(beheiry.label, 'Shaker El-Beheiry, p. 88');
    expect(beheiry.labelWithNote, contains('part 2'));
    expect(beheiry.part, 'part 2');
    expect(leithy.label, 'El-Leithy, p. 41');
  });

  test('a value the app chose says so, and is not painted as a gap', () {
    // The red NO SOURCE badge belongs to a number nobody can account for. A
    // stiffness solution or a value this app chose are accounted for, and a red
    // badge on them read as "this is broken" on the two screens he named.
    expect(office.label, startsWith('office value:'));
    expect(office.isOfficeValue, isTrue);
    expect(office.badge, contains('office'));
    expect(
      const SourceRef.method('unit-load theorem').badge,
      contains('method'),
    );
    expect(const SourceRef.unaccounted('nothing').badge, contains('NO SOURCE'));
  });

  test('two sources are equal when they say the same thing', () {
    expect(const SourceRef.code('Eq 3-15', page: '3-5'), equals(code));
    expect(const SourceRef.code('Eq 3-15', page: '3-6'), isNot(equals(code)));
  });

  testWidgets(
    'the line prints the badge and the reference in the kind colour',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.dark),
          home: const Scaffold(
            body: Column(children: [SourceLine(code), SourceLine(office)]),
          ),
        ),
      );
      expect(find.textContaining('● code'), findsOneWidget);
      // The page marker prints as `p.3-5`, without the space after the dot,
      // and that is deliberate: SourceLine draws the reference as its own
      // left-to-right run so an Arabic paragraph cannot reorder the digits,
      // and `p.` with a space breaks that run into two. The old expectation
      // was the badge-less label form, which no screen prints any more.
      expect(
        find.textContaining('ECP 203-2025 Eq 3-15, p.3-5'),
        findsOneWidget,
      );
      expect(find.textContaining('◇ office'), findsOneWidget);
    },
  );
}
