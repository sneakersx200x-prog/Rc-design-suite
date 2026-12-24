// The guide as a page: the flow line, the steps, and the limits.
//
// A screen of its own, in its own file, because a screen built inside the row
// that opens it is a screen the app's reachability check cannot see - and it was
// right: a page nobody can push is a page that does not exist.
import 'package:material_ui/material_ui.dart';

import 'usage_guide.dart';

/// The guide as its own page: the flow, then the steps, then the limits.
class UsageGuideScreen extends StatelessWidget {
  const UsageGuideScreen({super.key, required this.guide});

  final UsageGuide guide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.62);
    const arabic = ['NotoSansArabic'];
    TextStyle style(double size, Color colour, {FontWeight? weight, double h = 1.45}) =>
        TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: arabic,
          fontSize: size,
          height: h,
          color: colour,
          fontWeight: weight,
        );
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        title: Text(
          guide.title,
          style: style(16, scheme.onSurface, weight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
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
                Text(
                  guide.subtitle,
                  style: style(9.5, muted),
                ),
                const SizedBox(height: 6),
                Text(
                  guide.flow,
                  style: style(12.5, scheme.onSurface, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final s in guide.steps) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: scheme.onSurface.withValues(alpha: 0.10),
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
                      color: scheme.onSurface.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s.n,
                      style: style(
                        11,
                        scheme.onSurface,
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
                            scheme.onSurface,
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
      ),
    );
  }
}
