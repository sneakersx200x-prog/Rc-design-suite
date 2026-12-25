// The assistant, one tap from any sheet.
//
// Every module screen carries it in its top bar, because the question "what is
// this field" arrives while the reader is looking at the field, not after he has
// found a menu. It opens the same page the drawer opens: one assistant, two
// doors, no second copy of the search.
import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../l10n.dart';
import 'assistant_screen.dart';

class AssistantAction extends StatelessWidget {
  const AssistantAction({super.key, this.initialQuestion});

  /// A question to run on open, for a field's own "إيه ده؟" button.
  final String? initialQuestion;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tr('Ask the assistant'),
      icon: const Icon(Icons.help_outline, size: 20),
      onPressed: () => Navigator.of(context).push(
        appRoute<void>(
          (_) => AssistantScreen(initialQuestion: initialQuestion),
        ),
      ),
    );
  }
}
