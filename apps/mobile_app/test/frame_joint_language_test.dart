import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/frame_joint_checks.dart';
import 'package:astruct/seismic_engine.dart';

// The joint check rows say what the clause asks, in the language on screen.
//
// The sentence was Arabic only, and the English screen fell back to the clause
// number and the page: a row that named the check but never said it. These
// tests hold the twins and the wiring.

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  test('every row the checks build carries both languages', () {
    final rows = frameJointChecks(
      columnLeastMm: 500,
      columnLargestMm: 700,
      columnDepthAlongBeamMm: 600,
      largestBeamBarThroughJointMm: 20,
      grade: DuctilityLevel.limited,
      beamCapacitiesKNm: const [200, 200],
      columnCapacityBelowKNm: 300,
      columnCapacityAboveKNm: 300,
      axialKN: 1200,
      grossAreaMm2: 350000,
      fcu: 30,
    );
    expect(rows, isNotEmpty);
    for (final c in rows) {
      expect(c.textEn, isNotNull, reason: 'no English for ${c.key}');
      expect(c.noteEn, isNotNull, reason: 'no English note for ${c.key}');
      expect(
        _arabic.hasMatch(c.textIn(arabic: false)),
        isFalse,
        reason: 'Arabic in the English sentence: ${c.textEn}',
      );
      expect(
        _arabic.hasMatch(c.noteIn(arabic: false)),
        isFalse,
        reason: 'Arabic in the English note: ${c.noteEn}',
      );
      expect(c.textIn(arabic: true), c.text);
    }
  });

  test('the not-asked rows carry the English of why', () {
    final rows = frameJointChecks(
      columnLeastMm: 500,
      columnLargestMm: 700,
      columnDepthAlongBeamMm: 600,
      largestBeamBarThroughJointMm: 20,
      grade: DuctilityLevel.limited,
      beamCapacitiesKNm: const [200, 200],
      columnCapacityBelowKNm: 300,
      columnCapacityAboveKNm: 300,
      axialKN: 1200,
      grossAreaMm2: 350000,
      fcu: 30,
    );
    final notAsked = rows.where(
      (r) => r.state == FrameJointCheckState.notAsked,
    );
    expect(notAsked, isNotEmpty);
    for (final c in notAsked) {
      expect(c.noteEn, isNotNull, reason: 'no English note for ${c.key}');
      expect(_arabic.hasMatch(c.noteIn(arabic: false)), isFalse);
    }
  });

  test('the screen draws the twin, not the Arabic field', () {
    final src = File('lib/portal_frame_screen.dart').readAsStringSync();
    expect(src, contains('c.textIn(arabic: true)'));
    expect(src, contains('c.textIn(arabic: false)'));
    expect(src, isNot(contains('? (\${c.item}) \${c.text}')));
    expect(src, contains('c.noteIn(arabic: isArabic)'));
  });
}
