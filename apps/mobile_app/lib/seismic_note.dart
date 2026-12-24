import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'design/tokens.dart';

/// The one line the footing and pile screens carry about seismic actions.
///
/// It is here rather than copied into both screens so the two cannot drift:
/// when ECP 201 §8 is implemented, this file changes once. The wording is
/// deliberately about what reaches the screen, not about what the clause asks:
/// the app has no seismic combination anywhere in its load chain, so the screen
/// is not withholding a check, it has nothing to check against.
class SeismicNote extends StatelessWidget {
  const SeismicNote({super.key});

  static const String text =
      'Not checked against seismic actions: no seismic combination reaches '
      'this screen, and ECP 201 §8 is not implemented yet.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 13, color: context.palette.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tr(text),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9.5,
                height: 1.45,
                color: context.palette.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
