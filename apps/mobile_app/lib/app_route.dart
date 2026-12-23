import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

/// A pushed screen that follows the language.
///
/// A route's page is built once and kept, and the language is read as a static
/// by every screen, so a language switch used to leave every screen already in
/// the stack with the words it was built with. Every push goes through this, so
/// a change rebuilds the screen from its own constructor in the reader's
/// language, and the stack itself is left alone: he keeps the screen he was on.
///
/// The theme is not part of this any more. The palette is published above the
/// navigator as an inherited value, so a screen already on the stack rebuilds
/// itself when the theme changes; keying the route on the theme as well threw
/// the page away and rebuilt it, which is the restart the switch was supposed
/// to stop needing.
Route<T> appRoute<T>(WidgetBuilder page) =>
    MaterialPageRoute<T>(builder: (_) => _FollowsSettings(page: page));

class _FollowsSettings extends StatelessWidget {
  const _FollowsSettings({required this.page});

  final WidgetBuilder page;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, _) => KeyedSubtree(
        // The key is the language. A screen's page is usually a const widget,
        // and an identical widget is never rebuilt: rebuilding this wrapper
        // alone handed the element the same instance and the screen stayed in
        // the old words.
        key: ValueKey(AppState.instance.language),
        child: page(context),
      ),
    );
  }
}
