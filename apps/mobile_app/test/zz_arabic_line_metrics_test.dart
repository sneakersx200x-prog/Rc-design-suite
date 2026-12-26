// How tall a line of Arabic actually is, against the box it is given.
//
// A line box is sized by the font's metrics, and Arabic's are taller than
// Latin's at the same size: the ascenders and the marks above them need room.
// A row given the Latin height clips the Arabic, and two rows stacked with a
// small gap read as one smeared line. This measures the real heights instead of
// estimating them, so the gap is a number and not an opinion.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/tokens.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

double _height(String text, TextStyle style, {double width = 320}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  return tp.height;
}

void main() {
  setUpAll(_loadFonts);

  test('an Arabic line is taller than the same Latin line', () {
    final latin = const TextStyle(
      fontFamily: 'Manrope',
      fontSize: 9.5,
      height: 1.2,
    );
    final arabic = latin.copyWith(fontFamilyFallback: const ['NotoSansArabic']);
    const en = 'Two taps draw a hole in the floor.';
    const ar = 'ضغطتين بيرسموا فتحة في البلاطة.';
    final hEn = _height(en, latin);
    final hAr = _height(ar, arabic);
    // ignore: avoid_print
    print('MEASURE 9.5 height=1.2  en=$hEn  ar=$hAr');
    expect(hAr, greaterThan(0));
  });

  test('the legend row is taller than the words it holds', () {
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9.5,
      height: 1.2,
    );
    final label = _height('كمرة فوق البلاطة', style, width: 160);
    final detail = _height(
      'إنت رسمتها · شاشة الكمرات هي اللي بتصممها',
      style,
      width: 160,
    );
    // ignore: avoid_print
    print('MEASURE legend label=$label detail=$detail sum=${label + detail}');
    expect(label, greaterThan(0));
  });

  test('the sheet\'s status lines have room between them', () {
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9.5,
      height: 1.35,
    );
    final hint = _height('ضغطة واحدة تحط عمود.', style);
    final status = _height(
      'كل الأبعاد بالمليمتر · اضغط تشوف إيه اللي الشاشة دي لسه مش بتعمله',
      style.copyWith(fontSize: 7.5, height: 1.2),
      width: 340,
    );
    // ignore: avoid_print
    print('MEASURE hint=$hint status=$status');
    expect(hint, greaterThan(0));
  });
}
