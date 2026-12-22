import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

// The 3D view removes a wall, so it says so, in both languages.
//
// A caption that exists only in English leaves an Arabic screen with a wall
// missing and no explanation, which is the one thing the view must not do.

const _caption =
    'The wall facing you is drawn open, and the flights are drawn through the '
    'structure so they can be seen. Nothing else is removed from the model.';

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
      expect(tr(_caption), _caption);
      AppState.instance.setLanguage('ar');
      final arabic = tr(_caption);
      expect(arabic, isNot(_caption), reason: 'the caption has no Arabic');
      expect(
        RegExp(r'[\u0600-\u06FF]').hasMatch(arabic),
        isTrue,
        reason: 'the Arabic caption carries no Arabic letters',
      );
      AppState.instance.setLanguage('en');
    },
  );
}
