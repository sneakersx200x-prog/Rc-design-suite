import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/tokens.dart';

String hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';

double ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('ink table', () {
    final light = SheetPalette.light, dark = SheetPalette.dark;
    for (final e in kNavCatalogue) {
      final before = e.ink;
      final after = ModuleInk.on(e.ink, light);
      print(
        '${e.id}\t${hex(before)}\t${ratio(before, light.ground).toStringAsFixed(2)}'
        '\t${hex(after)}\t${ratio(after, light.ground).toStringAsFixed(2)}'
        '\t${ratio(before, dark.ground).toStringAsFixed(1)}',
      );
    }
    print('grounds ${hex(light.ground)} ${hex(dark.ground)}');
  });
}
