import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

// The 3D view removes a wall, so it says so, in both languages.
//
// A caption that exists only in English leaves an Arabic screen with a wall
// missing and no explanation, which is the one thing the view must not do.

// The caption the 3D view prints, both states. The sentence it replaced - a
// wall opened and flights drawn through the structure - described a drawing the
// view no longer makes, and outlived it in this file.
const _withStair =
    'Nothing is removed from the model and nothing is added to it: every column, '
    'beam and floor you entered is drawn where you put it, with the opening in '
    'the bay you marked for the stair.';
const _withoutStair =
    'Nothing is removed from the model and nothing is added to it: every column, '
    'beam and floor you entered is drawn where you put it. No bay is marked for '
    'the stair, so no opening is drawn.';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-caption-test');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'the cut-away caption is written in Arabic too, not left in English',
    () {
      for (final caption in [_withStair, _withoutStair]) {
        expect(tr(caption), caption);
        AppState.instance.setLanguage('ar');
        final arabic = tr(caption);
        expect(arabic, isNot(caption), reason: 'the caption has no Arabic');
        expect(
          RegExp(r'[\u0600-\u06FF]').hasMatch(arabic),
          isTrue,
          reason: 'the Arabic caption carries no Arabic letters',
        );
        AppState.instance.setLanguage('en');
      }
    },
  );
}
