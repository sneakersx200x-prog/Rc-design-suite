@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_engine.dart';

import 'app_frame.dart';

/// This golden is one fixed page on the app's dark sheet, so it draws with the
/// dark palette by name instead of reading one from a tree.
const _dark = SheetPalette.dark;

const rows = [
  ['F1', FootingType.corner, 949.741, 500.0, 54.2347, 80.3542],
  ['F2', FootingType.edge, 1997.818, 450.0, 63.1329, 44.950909],
  ['F3', FootingType.corner, 949.741, 500.0, 53.8278, 80.3542],
  ['F4', FootingType.edge, 1632.865, 500.0, 40.821632, 100.683],
  ['F5', FootingType.interior, 2872.903, 500.0, 71.822564, 71.822564],
  ['F6', FootingType.edge, 1632.865, 500.0, 40.821632, 100.683],
  ['F7', FootingType.edge, 1632.865, 500.0, 40.821632, 100.496],
  ['F8', FootingType.interior, 2865.028, 500.0, 71.625689, 71.625689],
  ['F9', FootingType.edge, 1632.865, 500.0, 40.821632, 100.496],
];

FootingInput mk(List<Object> r) => FootingInput(
  code: r[0] as String,
  type: r[1] as FootingType,
  puKN: r[2] as double,
  columnBMm: r[3] as double,
  columnHMm: r[3] as double,
  mxKNm: r[4] as double,
  myKNm: r[5] as double,
);

String ltrNums(String s) => s.replaceAllMapped(
  RegExp('[\u0660-\u0669]+(?:[\u066B\u066C.,][\u0660-\u0669]+)*'),
  (m) => '\u202D${m[0]}\u202C',
);

Widget cell(String t, {bool head = false, Color? color, bool rtl = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Text(
        t,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: head ? 9.5 : 10.5,
          fontWeight: head ? FontWeight.w700 : FontWeight.w500,
          color: color ?? (head ? _dark.ink : _dark.inkSoft),
        ),
      ),
    );

void main() {
  testWidgets('the nine b498 footings, before and after the iteration', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final lines = <List<String>>[];
    for (final r in rows) {
      final before = FootingsDesign(
        const FootingsConfig(
          qAllow: 250,
          foundingDepth: 1.5,
          fcu: 30,
          fy: 400,
          serviceRatio: 1.44496908375492,
          iterateSizing: false,
        ),
        [mk(r)],
      ).results.first;
      final after = FootingsDesign(
        const FootingsConfig(
          qAllow: 250,
          foundingDepth: 1.5,
          fcu: 30,
          fy: 400,
          serviceRatio: 1.44496908375492,
        ),
        [mk(r)],
      ).results.first;
      final moved = (before.sizeBM - after.sizeBM).abs() > 1e-9;
      lines.add([
        before.code,
        before.thicknessMm.toStringAsFixed(0),
        before.netAllowable.toStringAsFixed(1),
        after.netAllowable.toStringAsFixed(1),
        before.sizeBM.toStringAsFixed(2),
        after.sizeBM.toStringAsFixed(2),
        before.dPunching.toStringAsFixed(1),
        after.dPunching.toStringAsFixed(1),
        moved ? 'YES' : 'no',
      ]);
    }

    await tester.pumpWidget(
      appFrame(
        Container(
          color: _dark.card,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الضغط الصافي المسموح على السمك المعتمد',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _dark.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'b498، تسع قواعد فعّالة. الشمال: الشيت بمرور واحد على ٦٠٠ مم. '
                'اليمين: التطبيق على السمك اللي التصميم اعتمده.',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 10.5,
                  height: 1.4,
                  color: _dark.muted,
                ),
              ),
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Table(
                  columnWidths: const {
                    0: FixedColumnWidth(50),
                    1: FixedColumnWidth(40),
                    2: FixedColumnWidth(52),
                    3: FixedColumnWidth(52),
                    4: FixedColumnWidth(46),
                    5: FixedColumnWidth(46),
                    6: FixedColumnWidth(46),
                  },
                  border: TableBorder.all(color: _dark.hairline, width: 0.6),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: _dark.fill.withValues(alpha: 0.05),
                      ),
                      children: [
                        cell('القاعدة', head: true, rtl: true),
                        cell('السمك مم', head: true, rtl: true),
                        cell('المسموح شيت', head: true, rtl: true),
                        cell('المسموح تطبيق', head: true, rtl: true),
                        cell('مقاس شيت', head: true, rtl: true),
                        cell('مقاس تطبيق', head: true, rtl: true),
                        cell('خطوة', head: true, rtl: true),
                      ],
                    ),
                    for (final l in lines)
                      TableRow(
                        children: [
                          cell(l[0]),
                          cell(l[1]),
                          cell(l[2]),
                          cell(l[3], color: const Color(0xFF2F6B3C)),
                          cell(l[4]),
                          cell(l[5]),
                          cell(
                            l[8] == 'no' ? 'لأ' : 'أيوه',
                            color: const Color(0xFF52667D),
                            rtl: true,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ltrNums(
                  'المسموح بينزل ٠٫٨٠ كيلو نيوتن/م² في كل صف. ومقاس القاعدة وعمق الثقب ما '
                  'اتحركوش في ولا صف: التسعة كلهم نفس المقاس ونفس العمق قبل وبعد، '
                  'لأن ٠٫٣٦٪ مش بتعدّي خطوة ٥٠ مم. ونفس العيب موجود في شيت صاحب '
                  'المشروع، فالطرفين بينزلوا مع بعض وكلاهما عالي بـ ٠٫٨٠، وعشان كده '
                  'مفيش حاجة بتتحرك، مش لأن العيب كان غير مؤثر.',
                ),
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 10.5,
                  height: 1.4,
                  color: _dark.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/footing_sizing_table.png'),
    );
  });
}
