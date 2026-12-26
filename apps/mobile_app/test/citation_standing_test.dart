import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/assistant/assistant_kb.dart';
import 'package:astruct/assistant/citation_standing.dart';
import 'package:astruct/citation_status.dart';

// The assistant prints a clause number beside every answer, and this is what
// keeps that number honest: the register says which clauses were read on the
// page and which are only index entries, and the answer says which one it is.
//
// The defect this guards against is not a wrong number. It is a right-looking
// number: «بند 6-10-6 ص 6-103» can be formatted perfectly and point at a clause
// that does not exist, and an engineer cannot tell the difference unless the
// app tells him.
void main() {
  test('the copy of the register is the register', () {
    // 336 numbers when this was written; the point of the floor is that a
    // generator that wrote nothing fails here instead of shipping an empty map.
    expect(kCitationStanding.length, greaterThan(300));
    expect(kCitationStanding['6-7-3'], 'verified');
    expect(kCitationStanding['4-2-2-1-4'], 'pending');
    expect(kCitationStanding['3-5-3'], 'absent');
  });

  test('a read clause and an index entry are told apart', () {
    expect(standingOf('6-7-3'), CitationStanding.verified);
    expect(standingOf('4-2-2-1-4'), CitationStanding.pending);
    expect(standingOf('3-5-3'), CitationStanding.absent);
  });

  test('the letter the code prints is not part of the number', () {
    expect(clauseNumber('بند 4-2-2-1-4-أ'), '4-2-2-1-4');
    expect(clauseNumber('بند ٤-٢-٢-١-٤-أ'), '4-2-2-1-4');
    expect(standingOf('بند ٤-٢-٢-١-٤-أ'), CitationStanding.pending);
  });

  test('a table is a table, and the app claims nothing about reading it', () {
    expect(standingOf('جدول 4-11'), CitationStanding.notAClause);
    expect(standingNote(CitationStanding.notAClause, arabic: true), isNull);
    expect(standingOf('شكل 6-4'), CitationStanding.notAClause);
  });

  test('a number the register never saw says so', () {
    expect(standingOf('9-9-9-9-9'), CitationStanding.unlisted);
    final note = standingNote(CitationStanding.unlisted, arabic: true);
    expect(note, isNotNull);
    expect(note, contains('سجل'));
  });

  test('every standing but a table has words in both languages', () {
    for (final s in CitationStanding.values) {
      if (s == CitationStanding.notAClause) continue;
      expect(standingNote(s, arabic: true), isNotNull, reason: '$s');
      expect(standingNote(s, arabic: false), isNotNull, reason: '$s');
      expect(standingForPrompt(s).trim(), isNotEmpty, reason: '$s');
    }
  });

  test('every clause the assistant can print carries a standing', () {
    // Not "is verified": most of the guides' citations are not read yet, and
    // saying so is the point. What must not happen is a clause that reaches a
    // card with nothing to say about where it came from.
    var clauses = 0;
    for (final entry in kAssistantKb) {
      for (final c in entry.clauses) {
        clauses++;
        final standing = standingOf(c.ref);
        if (standing == CitationStanding.notAClause) continue;
        expect(
          standingNote(standing, arabic: true),
          isNotNull,
          reason: '${entry.id} cites ${c.ref} with nothing said about it',
        );
      }
    }
    expect(clauses, greaterThan(50));
  });
}
