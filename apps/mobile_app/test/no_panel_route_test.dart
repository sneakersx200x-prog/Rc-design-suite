import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// lib/panel_screen.dart is a page whose own header reads NOT VERIFIED - DO NOT
// USE FOR FINAL DESIGN. It was reachable: slab_screen pushed it from a button
// beside the results. The button is gone, and this is the guard that keeps it
// gone - and that also keeps the file, because a file that is deleted is a file
// whose reason is forgotten.
//
// The rule: nothing outside panel_screen.dart may import it or name it. A new
// route, a new button, a new "let me just show it" - all red here.

void main() {
  test('no file in lib/ reaches panel_screen', () {
    final lib = Directory('lib');
    expect(lib.existsSync(), isTrue,
        reason: 'run this from the package root, where lib/ is');
    final offenders = <String>[];
    for (final f in lib.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('panel_screen.dart')) continue;
      // The citation register maps a file to the clause it implements; naming a
      // file there is a record, not a route to it.
      if (f.path.endsWith('citation_codes.dart')) continue;
      final src = f.readAsStringSync();
      if (src.contains('panel_screen.dart') || src.contains('PanelScreen')) {
        offenders.add(f.path);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'panel_screen is NOT VERIFIED and must not be reachable. '
          'Offenders: ${offenders.join(', ')}',
    );
  });
}
