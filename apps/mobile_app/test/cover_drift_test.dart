import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/project_store.dart';

// The cover card and the element sheet must check the same number.
//
// He edits the covers in one place. If an element sheet builds its own defaults
// instead of reading the store, the card can say the column is covered and the
// column sheet can say it is short, from the same project. This holds the two
// to one reader: whatever is written to the store is what every verdict sees.

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-cover-drift');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('a cover written to the store is the cover every verdict reads', () {
    final a = AppState.instance;
    a.touch('cover', 'column', 40);
    a.touch('cover', 'beam', 30);
    a.touch('cover', 'slab', 25);
    // The fire row is read at a period, so this test sets the one it means.
    a.touch('cover', 'fireHours', 2);

    final covers = coverInputsFromAppState();
    expect(covers.columnMm, 40);
    expect(covers.beamMm, 30);
    expect(covers.slabMm, 25);

    // And the verdicts follow the store, not a default: at 2 h the column needs
    // 40 mm, so a stored 40 meets it and a stored 25 does not.
    expect(covers.column.meetsOnPlainCover, isTrue);
    a.touch('cover', 'column', 25);
    final short = coverInputsFromAppState();
    expect(short.column.meetsOnPlainCover, isFalse);
    expect(short.column.belowFireMinimum, isTrue);
  });

  test(
    'the beam width and case come from the beam, not from a stored choice',
    () {
      final a = AppState.instance;
      // A stale value from an older project must not survive into the verdict.
      a.touch('cover', 'beamWidth', 120);
      a.touch('cover', 'beamContinuous', 'false');
      final covers = coverInputsFromAppState();
      expect(covers.beamWidthMm, 250, reason: 'the beam width is the beam own');
      expect(
        covers.beamContinuous,
        isTrue,
        reason: 'the frame is solved continuous',
      );
      expect(covers.beamWidthOk, isTrue);
    },
  );

  test(
    'the governing cover is the greater of durability and fire, per element',
    () {
      const covers = CoverInputs(durabilityCoverMm: 50, fireHours: 2);
      for (final f in [covers.slab, covers.beam, covers.column]) {
        final fire = f.fireMinimumMm;
        expect(
          f.governingCoverMm,
          fire > 50 ? fire : 50,
          reason: '${f.key}: governing cover must be MAX(durability, fire)',
        );
      }
    },
  );
}
