@Tags(['golden'])
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/material_tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/building_model.dart';

void main() {
  testWidgets('the six material cards on the real footings', (tester) async {
    final d = footingsForModel(BuildingModel(), config: sampleFootingsConfig);
    var concrete = 0.0, steel = 0.0, formwork = 0.0;
    for (final r in d.results) {
      concrete += r.concreteM3;
      steel += r.kgTotal;
      formwork += r.formworkM2;
    }
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: SheetScope(
          palette: SheetPalette.dark,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: SheetPalette.dark.ground,
              child: RepaintBoundary(
                key: key,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: 3 * 156 + 24,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final m in MaterialTokens.all)
                          MaterialCard(
                            name: m.$1,
                            colour: m.$2,
                            icon: Icons.square_outlined,
                            value: switch (m.$1) {
                              'Concrete' => concrete,
                              'Steel' => steel,
                              'Formwork' => formwork,
                              _ => null,
                            },
                            unit: switch (m.$1) {
                              'Concrete' => 'm³',
                              'Steel' => 'kg',
                              'Formwork' => 'm²',
                              'Excavation' => 'm³',
                              'Aggregate' => 'm³',
                              _ => 'kg',
                            },
                            note:
                                '${d.results.length} footings, from the engine',
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late Uint8List bytes;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      bytes = data!.buffer.asUint8List();
      final out = File('/downloads/dash_materials_first.png');
      await out.writeAsBytes(bytes);
      // ignore: avoid_print
      print('WROTE ${out.path} ${bytes.length}');
    });
    expect(bytes.lengthInBytes, greaterThan(1000));
    print('NUMBERS concrete=$concrete steel=$steel formwork=$formwork');
  });
}
