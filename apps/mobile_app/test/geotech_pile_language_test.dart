import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

// The guard on the pile path.
//
// The pile cards and the pile notes are printed on the sheet the technical
// office reads, and that sheet is English. A note that only exists in Arabic
// does not reach it, and an empty row reads as "there is nothing to say" - a
// worse claim than "not translated yet". So: every Arabic note has its English
// twin, the two lists are the same length, and the English output carries no
// Arabic character.

final _arabic = RegExp(r'[\u0600-\u06FF]');

bool _hasArabic(String s) => _arabic.hasMatch(s);

List<SoilLayer> _layers() => const [
  SoilLayer(fromM: 0, toM: 3, kind: SoilKind.fill, gammaKnm3: 17),
  SoilLayer(fromM: 3, toM: 9, kind: SoilKind.sand, sptN: 12, gammaKnm3: 19),
  SoilLayer(fromM: 9, toM: 14, kind: SoilKind.clay, cuKpa: 60, gammaKnm3: 18),
  SoilLayer(fromM: 14, toM: 20, kind: SoilKind.rock, gammaKnm3: 22),
];

void main() {
  test('every pile type carries both sentences', () {
    for (final entry in pileTypes.entries) {
      final info = entry.value;
      expect(
        info.constructionEn,
        isNotNull,
        reason: '${entry.key} has no English construction',
      );
      expect(info.useEn, isNotNull, reason: '${entry.key} has no English use');
      expect(
        _hasArabic(info.constructionIn(arabic: false)),
        isFalse,
        reason: '${entry.key} construction is still Arabic',
      );
      expect(
        _hasArabic(info.useIn(arabic: false)),
        isFalse,
        reason: '${entry.key} use is still Arabic',
      );
      expect(
        _hasArabic(info.constructionIn(arabic: true)),
        isTrue,
        reason: '${entry.key} construction lost its Arabic',
      );
    }
  });

  test('the note lists are built in the same branches, so they pair up', () {
    final src = File('lib/geotech_engine.dart').readAsStringSync();
    int count(String needle) =>
        RegExp(RegExp.escape(needle)).allMatches(src).length;
    expect(
      count('notes.add('),
      count('notesEn.add('),
      reason: 'a pile note was added in Arabic with no English twin',
    );
    expect(
      count('warnings.add('),
      count('warningsEn.add('),
      reason: 'a pile warning was added in Arabic with no English twin',
    );
  });

  test('the English pile path carries no Arabic, for every note it can add', () {
    // Inputs chosen to reach each note branch: no unit weight, fill at the tip,
    // sand with SPT and no phi, rock at the tip, a diameter outside the type's
    // range, and a bulb type.
    final cases = <PileInputs>[
      PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 12,
        layers: _layers(),
        gwtDepthM: 4,
      ),
      PileInputs(
        type: PileType.drivenPrecast,
        diameterMm: 2000,
        lengthM: 6,
        layers: const [
          SoilLayer(fromM: 0, toM: 10, kind: SoilKind.sand, sptN: 10),
        ],
        gwtDepthM: 2,
      ),
      PileInputs(
        type: PileType.underReamed,
        diameterMm: 500,
        lengthM: 18,
        layers: const [
          SoilLayer(fromM: 0, toM: 20, kind: SoilKind.rock, gammaKnm3: 22),
        ],
        gwtDepthM: 2,
      ),
      PileInputs(
        type: PileType.franki,
        diameterMm: 500,
        lengthM: 4,
        layers: const [
          SoilLayer(fromM: 0, toM: 10, kind: SoilKind.fill, gammaKnm3: 17),
        ],
        gwtDepthM: 1,
      ),
    ];
    for (final c in cases) {
      final r = pileCapacity(c);
      expect(
        r.notesIn(arabic: false).length,
        r.notes.length,
        reason: 'the English note list is a different length',
      );
      for (final note in r.notesIn(arabic: false)) {
        expect(_hasArabic(note), isFalse, reason: 'Arabic in: $note');
        expect(note.trim(), isNotEmpty);
      }
      for (final note in r.notesIn(arabic: true)) {
        expect(note.trim(), isNotEmpty);
      }
    }
  });

  test('the pile group warnings carry the same two lists', () {
    final g = pileGroup(
      totalLoadKN: 9000,
      base: PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 12,
        layers: _layers(),
        gwtDepthM: 4,
      ),
      foundingDepthM: 2,
      boreholeBottomM: 20,
      groundLevelM: 12,
    );
    expect(
      _hasArabic(g.bearingLayerEn),
      isFalse,
      reason: 'the tip layer name is still Arabic: ${g.bearingLayerEn}',
    );
    for (final w in g.warningsEn) {
      expect(_hasArabic(w), isFalse, reason: 'Arabic in: $w');
      expect(w.trim(), isNotEmpty);
    }
  });

  test('the layer messages and the sanity note speak both', () {
    final gap = readBoreholes(
      '{"holes":[{"id":"BH-9","layers":[{"from":0,"to":3,"kind":1},'
      '{"from":6,"to":9,"kind":1}]}]}',
    );
    expect(gap.failed, isTrue);
    expect(_hasArabic(gap.error), isTrue);
    expect(
      _hasArabic(gap.errorIn(arabic: false)),
      isFalse,
      reason: 'the layer gap message is still Arabic in English',
    );
    expect(gap.errorIn(arabic: true), gap.error);

    final note = qAllSanityNote(
      const SoilLayer(
        fromM: 0,
        toM: 3,
        kind: SoilKind.clay,
        cuKpa: 50,
        qAllKpa: 900,
      ),
    );
    expect(note, isNotNull);
    expect(_hasArabic(note!.explanationEn), isFalse);
    expect(_hasArabic(note.explanation), isTrue);
  });
}
