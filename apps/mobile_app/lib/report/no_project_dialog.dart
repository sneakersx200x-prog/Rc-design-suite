// What a screen says when a page is asked for with no project open.
//
// The refusal is the app's, not the platform's, so the dialog has to read like
// one: what happened, and a way to do something about it. A message with no
// button is a dead end, and the engineer's next move is to leave the screen
// looking for a project in a menu he does not know.

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../projects_screen.dart';

/// True when [error] is the refusal rather than a fault in making the file.
bool isNoProject(Object error) =>
    '$error'.toLowerCase().contains('no project');

/// Shows why an export stopped. When the reason is that nothing is open, the
/// dialog offers the way to open something.
Future<void> showExportFailure(
  BuildContext context,
  Object error, {
  required String title,
}) async {
  final blocked = isNoProject(error);
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: blocked
            ? Text(
                tr(
                  'No project is open, so there is nothing to report. Open a project, or make one, and the page is made from its own numbers.',
                ),
              )
            : SelectableText('$error'),
      ),
      actions: [
        if (blocked)
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProjectsScreen()),
              );
            },
            child: Text(tr('Open a project')),
          ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(tr('Close')),
        ),
      ],
    ),
  );
}
