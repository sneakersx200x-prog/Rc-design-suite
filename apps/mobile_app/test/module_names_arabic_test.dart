import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/l10n.dart';

// Every module reads Arabic when the reader's language is Arabic.
//
// The modules page and the drawer print a module's name and nothing else: a
// row with no Arabic entry prints the English word inside an Arabic list, and
// a reader scanning for 'السلالم' walks past a card that says 'Stairs'. Three
// of them shipped that way - Stairs, The building, Layout - because the
// dictionary was filled screen by screen and the module list was written last.
//
// This guard reads the catalogue, not a screen: a module added without its
// Arabic fails here, on the commit that adds it, and not on a phone.

/// Any Arabic letter. A name with none of these is not Arabic, whatever it is.
final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  setUp(() => AppState.instance.setLanguage('ar'));
  tearDown(() => AppState.instance.setLanguage('en'));

  test('every module name is Arabic in Arabic', () {
    for (final entry in kNavCatalogue) {
      final name = tr(entry.title);
      expect(
        name,
        isNot(entry.title),
        reason: 'the module ${entry.id} has no Arabic entry',
      );
      expect(
        _arabic.hasMatch(name),
        isTrue,
        reason: 'the module ${entry.id} reads "$name" in Arabic',
      );
    }
  });

  test('the three group names are Arabic in Arabic', () {
    for (final group in NavGroup.values) {
      expect(
        _arabic.hasMatch(group.labelAr),
        isTrue,
        reason: 'the group ${group.name} reads "${group.labelAr}"',
      );
    }
  });
}
