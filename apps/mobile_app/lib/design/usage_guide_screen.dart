// The guide as a page: the flow line, the steps, and the limits.
//
// A screen of its own, in its own file, because a screen built inside the row
// that opens it is a screen the app's reachability check cannot see - and it was
// right: a page nobody can push is a page that does not exist.
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'sheet_scaffold.dart';
import 'tokens.dart';
import 'usage_guide.dart';

/// The guide as its own page: the flow, then the steps, then the limits.
class UsageGuideScreen extends StatelessWidget {
  const UsageGuideScreen({super.key, required this.guide});

  final UsageGuide guide;

  @override
  Widget build(BuildContext context) {
    // The one place a guide picks its language: every line below comes from the
    // localized copy, so a screen set to English never opens an Arabic guide.
    final guide = this.guide.localized();
    // The sheet's own palette, the one every other sheet screen paints with.
    // This page used the Material colour scheme, so it came out a different
    // shade of the same app: two guides opened from two cards looked like two
    // products.
    final p = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final muted = p.muted;
    const arabic = ['NotoSansArabic'];
    TextStyle style(
      double size,
      Color colour, {
      FontWeight? weight,
      double h = 1.45,
    }) => TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: arabic,
      fontSize: size,
      height: h,
      color: colour,
      fontWeight: weight,
    );
    return SheetScaffold(
      title: guide.title,
      subtitle: guide.subtitle,
      // A guide has no numbers to grade, so the bar carries no verdict. It
      // does carry the count, in the same chip and the same colour the step
      // guide's bar carries it in: the two kinds of guide read as one page.
      stateWord: trf('{0} STEPS', ['${guide.steps.length}']),
      stateColor: MColors.blue500,
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(guide.subtitle, style: style(9.5, muted)),
              const SizedBox(height: 6),
              Text(
                guide.flow,
                style: style(12.5, p.ink, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final s in guide.steps) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: p.hairline,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.fill,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s.n,
                    style: style(
                      11,
                      p.ink,
                      weight: FontWeight.w700,
                      h: 1.1,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.title,
                        style: style(
                          12,
                          p.ink,
                          weight: FontWeight.w700,
                          h: 1.25,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(s.line, style: style(11, muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (guide.notes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'حدود الشاشة',
            style: style(11.5, muted, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (final n in guide.notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: style(11, muted)),
                  Expanded(child: Text(n, style: style(11, muted))),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
