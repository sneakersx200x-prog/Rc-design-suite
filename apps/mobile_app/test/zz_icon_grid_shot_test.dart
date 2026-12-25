import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/module_glyphs.dart';
import 'package:astruct/design/modules_page.dart' show glyphOf;
import 'package:astruct/design/tokens.dart';

import 'app_frame.dart';

const _cards = [
  ('slabs', 'البلاطات', 'بلاطة صلبة، جداول الألواح'),
  ('beams', 'الكمرات', 'مقاومة عزم وقص'),
  ('columns', 'الأعمدة', 'محوري وثنائي المحور'),
  ('walls', 'الحوائط', 'حوائط قص، مساران'),
  ('footings', 'القواعد', 'قواعد منفردة'),
  ('combined-footing', 'قاعدة مشتركة', 'عمودان على قاعدة'),
  ('pile-cap', 'قاعدة خازوقية', 'خوازيق وتثبيت'),
  ('stairs', 'السلالم', 'قلبة واحدة، بلاطة باتجاه'),
];

void main() {
  for (final b in Brightness.values) {
    testWidgets('element marks grid ${b.name}', (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: appFrame(
            Builder(builder: (c) => _Panel(caption: b.name)),
            brightness: b,
            language: 'ar',
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final r =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await r.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '/tmp/grid-${b.name}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.caption});
  final String caption;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final body = Theme.of(context).textTheme.bodyMedium!;
    final small = Theme.of(context).textTheme.bodySmall!;
    return Scaffold(
      backgroundColor: p.ground,
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              caption,
              style: small.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: p.muted,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < _cards.length; i += 2)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i + 2 < _cards.length ? 12 : 0,
                ),
                child: Row(
                  children: [
                    for (var j = i; j < i + 2 && j < _cards.length; j++)
                      Padding(
                        padding: EdgeInsets.only(left: j == i + 1 ? 12 : 0),
                        child: _card(context, body, small, _cards[j]),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    TextStyle body,
    TextStyle small,
    (String, String, String) card,
  ) {
    final p = context.palette;
    final (id, label, detail) = card;
    return Container(
      width: 160,
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: ModuleGlyph(glyphOf(id), size: 40, weight: 2, accent: deckInkOf(id)),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: body.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: small.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: p.muted,
            ),
          ),
        ],
      ),
    );
  }
}
