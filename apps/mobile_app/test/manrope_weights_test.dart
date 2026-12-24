// Manrope is a variable font whose wght axis defaults to 200, and the text
// engine does not apply fontWeight to a variable font: every string in the app
// was drawn ExtraLight whatever the code asked for. These tests load the font
// the app actually ships and measure, because a weight that renders the same at
// 200 and 700 is a weight that is not there.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _load(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

double _width(String text, FontWeight w) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontFamily: 'Manrope', fontSize: 20, fontWeight: w),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return painter.width;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final w in [200, 400, 700]) {
      await _load('Manrope', 'assets/fonts/Manrope-w$w.ttf');
    }
  });

  test('the weight the code asks for is the weight that is drawn', () {
    const text = 'Site layout 8.00 m';
    final light = _width(text, FontWeight.w200);
    final regular = _width(text, FontWeight.w400);
    final bold = _width(text, FontWeight.w700);
    expect(
      regular,
      isNot(closeTo(light, 0.01)),
      reason: 'w400 and w200 drew the same width, so the weight is not applied',
    );
    expect(
      bold,
      isNot(closeTo(regular, 0.01)),
      reason: 'w700 and w400 drew the same width, so the weight is not applied',
    );
    // Heavier is wider, in this face, and the order is what a reader sees.
    expect(light, lessThan(regular));
    expect(regular, lessThan(bold));
  });

  test('the variable file is no longer the one the app ships', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('assets/fonts/Manrope.ttf'), isFalse);
    for (final w in [200, 300, 400, 500, 600, 700, 800]) {
      expect(pubspec.contains('assets/fonts/Manrope-w$w.ttf'), isTrue);
      expect(File('assets/fonts/Manrope-w$w.ttf').existsSync(), isTrue);
    }
  });
}
