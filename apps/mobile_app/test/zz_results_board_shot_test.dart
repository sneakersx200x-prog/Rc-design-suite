import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/results_board.dart';
import 'package:astruct/family_verdict.dart';
import 'app_frame.dart';

void main() {
  for (final b in [Brightness.dark, Brightness.light]) {
    testWidgets('results board ${b.name}', (t) async {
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
                child: ResultsBoard(
                  verdict: const FamilyVerdict(
                    fail: 0,
                    review: 4,
                    open: 2,
                    clean: 6,
                    empty: 1,
                  ),
                  checks: const [
                    BoardCheck(
                      label: 'الأدوار مقابل المسموح',
                      value: '5',
                      maxLimit: '6',
                      utilisation: 0.83,
                    ),
                    BoardCheck(
                      label: 'سماكة البلاطة',
                      value: '140 mm',
                      minLimit: '134.7',
                      utilisation: 0.96,
                    ),
                    BoardCheck(
                      label: 'أعمق كمرة',
                      value: '700 mm',
                      maxLimit: '900',
                      utilisation: 0.78,
                    ),
                    BoardCheck(
                      label: 'القواعد / مساحة البلان',
                      value: '0.411',
                      maxLimit: '0.50',
                      utilisation: 0.82,
                    ),
                    BoardCheck(
                      label: 'الأسمنت في الخلطة',
                      note: 'خلطة استرشادية، غير معتمدة',
                      value: '417 kg/m³',
                      maxLimit: '450',
                      utilisation: 0.93,
                    ),
                    BoardCheck(
                      label: 'انحناء / قص البلاطة',
                      note: 'المراجعة غير مكتملة',
                      value: '0 fails',
                      state: BoardState.review,
                    ),
                    BoardCheck(label: 'تحذيرات الكمرات', note: 'حالات للمراجعة'),
                    BoardCheck(label: 'تحذيرات الأعمدة', note: 'حالات للمراجعة'),
                  ],
                ),
              ),
            ),
            brightness: b,
            language: 'ar',
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 400));
      await t.runAsync(() async {
        final r = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await r.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${Directory.systemTemp.path}/results-${b.name}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
