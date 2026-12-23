import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_engine.dart';

import 'app_frame.dart';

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

Widget cell(String t, {bool head = false, Color? color}) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
  child: Text(
    t,
    textDirection: TextDirection.ltr,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontSize: head ? 9.5 : 10.5,
      fontWeight: head ? FontWeight.w700 : FontWeight.w500,
      color: color ?? (head ? Sheet.p.ink : Sheet.p.inkSoft),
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
        const FootingsConfig(iterateSizing: false),
        [mk(r)],
      ).results.first;
      final after = FootingsDesign(const FootingsConfig(), [
        mk(r),
      ]).results.first;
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
          color: Sheet.p.card,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Net allowable on the adopted thickness',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Sheet.p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'b498, nine active footings. Left: the sheet single pass on 600 mm. '
                'Right: iterated on the adopted thickness.',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10.5,
                  height: 1.4,
                  color: Sheet.p.muted,
                ),
              ),
              const SizedBox(height: 12),
              Table(
                columnWidths: const {
                  0: FixedColumnWidth(50),
                  1: FixedColumnWidth(40),
                  2: FixedColumnWidth(52),
                  3: FixedColumnWidth(52),
                  4: FixedColumnWidth(46),
                  5: FixedColumnWidth(46),
                  6: FixedColumnWidth(46),
                },
                border: TableBorder.all(color: Sheet.p.hairline, width: 0.6),
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: Sheet.p.fill.withValues(alpha: 0.05),
                    ),
                    children: [
                      cell('footing', head: true),
                      cell('t mm', head: true),
                      cell('allow sheet', head: true),
                      cell('allow iter', head: true),
                      cell('B sheet', head: true),
                      cell('B iter', head: true),
                      cell('step', head: true),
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
                        cell(l[8], color: const Color(0xFF52667D)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'allow drops 0.80 kN/m2 on every row. No plan size moves and no '
                'punching depth moves either (277.05, 412.30, 276.92, 358.94, '
                '500.99, 358.94, 358.88, 500.13, 358.88 before and after): 0.36 '
                'per cent does not cross a 50 mm step.',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10.5,
                  height: 1.4,
                  color: Sheet.p.muted,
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
