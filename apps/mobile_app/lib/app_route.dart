import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'app_route.dart';

/// A pushed screen that follows the language and the theme.
///
/// A route's page is built once and kept. The language and the palette are read
/// as statics by every screen, so a switch used to leave every screen already in
/// the stack with the words and the colours it was built with, and rebuilt only
/// the widgets that happened to depend on an inherited widget. That is how a
/// screen came out half light and half dark in his recording, and how the bottom
/// bar stayed English under Arabic tiles.
///
/// Every push goes through this, so a change rebuilds the screen from its own
/// constructor in the reader's language and the current palette, and the stack
/// itself is left alone: he keeps the screen he was on.
Route<T> appRoute<T>(WidgetBuilder page) =>
    MaterialPageRoute<T>(builder: (_) => _FollowsSettings(page: page));

class _FollowsSettings extends StatelessWidget {
  const _FollowsSettings({required this.page});

  final WidgetBuilder page;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, _) => page(context),
    );
  }
}
