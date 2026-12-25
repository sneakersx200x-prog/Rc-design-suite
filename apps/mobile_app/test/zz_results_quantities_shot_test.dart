import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/results_quantities.dart';
import 'app_frame.dart';

/// The band a value is read against is a fact about the pair, so it is checked
/// on its own: below, inside, above, and the fourth case - a value whose band
/// has no document behind it, which is no band at all.
void main() {
  test('the band is decided by the value, not by the row', () {
    QuantityIndicator at(double v) => QuantityIndicator(
      nameEn: 'x',
      nameAr: 'س',
      unitEn: 'u',
      unitAr: 'و',
      value: v,
      min: 80,
      max: 150,
      rangeSourceEn: 'sheet',
      rangeSourceAr: 'الشيت',
    );
    expect(at(71.9).band, QuantityBand.below);
    expect(at(120).band, QuantityBand.inside);
    expect(at(180).band, QuantityBand.above);
    expect(at(80).band, QuantityBand.inside);
    expect(at(150).band, QuantityBand.inside);
  });

  test('a value with no band is not silently inside one', () {
    const i = QuantityIndicator(
      nameEn: 'x',
      nameAr: 'س',
      unitEn: 'u',
      unitAr: 'و',
      value: 0.387,
    );
    expect(i.computed, isTrue);
    expect(i.hasBand, isFalse);
    expect(i.band, isNull);
  });

  test('a missing engine number stays missing, and never becomes zero', () {
    final rows = QuantityIndicators.fromEngine(concreteM3: 40, steelKg: 2876);
    expect(rows[0].value, isNull, reason: 'no built area, so no rate');
    expect(rows[1].value, 71.9);
    expect(rows[2].value, isNull);
    expect(rows[2].computed, isFalse);
  });

  for (final shot in [
    (Brightness.dark, 'ar'),
    (Brightness.light, 'ar'),
    (Brightness.light, 'en'),
  ]) {
    testWidgets('quantity indicators ${shot.$1.name} ${shot.$2}', (t) async {
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: appFrame(
            Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: QuantityIndicatorsCard(
                  indicators: const [
                    // The deck's own numbers, on a design harness: the card is
                    // photographed, not the project.
                    QuantityIndicator(
                      nameEn: 'Concrete',
                      nameAr: 'الخرسانة',
                      unitEn: 'm³/m²',
                      unitAr: 'م³/م²',
                      value: 0.387,
                      decimals: 3,
                      noteEn: 'concrete volume over built area',
                      noteAr: 'حجم الخرسانة على المساحة المبنية',
                    ),
                    QuantityIndicator(
                      nameEn: 'Reinforcement',
                      nameAr: 'الحديد',
                      unitEn: 'kg/m³',
                      unitAr: 'كجم/م³',
                      value: 71.9,
                      decimals: 1,
                      min: 80,
                      max: 150,
                      rangeSourceEn: 'the deck',
                      rangeSourceAr: 'الديك',
                      noteEn: 'steel weight over concrete volume',
                      noteAr: 'وزن الحديد على حجم الخرسانة',
                    ),
                    QuantityIndicator(
                      nameEn: 'Built volume',
                      nameAr: 'الحجم المبني',
                      unitEn: 'm³',
                      unitAr: 'م³',
                      decimals: 1,
                    ),
                  ],
                ),
              ),
            ),
            brightness: shot.$1,
            language: shot.$2,
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 400));
      await t.runAsync(() async {
        final r = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await r.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('/downloads/shell').create(recursive: true);
        await File('/downloads/shell/quantities-${shot.$1.name}-${shot.$2}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
