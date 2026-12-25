import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No screen reads the Material colour scheme.
///
/// The app has one palette of its own - the sheet's - and every screen paints
/// from it. Five files had reached for `Theme.of(context).colorScheme` instead,
/// and every one of them was a defect nobody could see: Material's colours are
/// a light-and-dark pair that looks reasonable in the day, so the wrong colour
/// only shows on the dark sheet, and only sometimes. The white label on the
/// pale selection blue was one of those, not the only one.
///
/// The theme is where the scheme is built, so it is the one place allowed to
/// name it. Everything else asks the palette.
void main() {
  test('nothing outside the theme reads colorScheme', () {
    const allowed = {'lib/app_theme.dart', 'lib/design/system/tokens.dart'};
    final offenders = <String>[];
    for (final f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final path = f.path.replaceAll('\\', '/');
      if (allowed.contains(path)) continue;
      if (f.readAsStringSync().contains('colorScheme')) offenders.add(path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these files paint from the Material scheme instead of the sheet '
          'palette: ${offenders.join(', ')}',
    );
  });
}
