// The one export entry point for DXF, the way ExportPdfButton is the one for
// PDFs: a button that builds the drawing of the page it sits on and hands it to
// the phone's share sheet.
//
// It is deliberately a button and not a menu: one tap, one file, and the file's
// path is on screen after it is written, so a man who sends it by mistake or
// closes the share sheet still knows where it is.

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'dxf_action.dart';
import '../report/no_project_dialog.dart';

/// The export button for a shop drawing. [build] returns the DXF bytes; the
/// screen decides which element it is.
class ExportDxfButton extends StatefulWidget {
  const ExportDxfButton({
    super.key,
    required this.member,
    required this.project,
    required this.build,
    this.label = 'DXF drawing',
    this.icon = Icons.architecture_outlined,
  });

  /// What the file is called: the member, then the project.
  final String member;

  /// The project's own name, or null for the demo model.
  final String? project;

  /// Builds the bytes, from the same design the screen is showing.
  final Future<List<int>> Function(String projectName, bool isDemo) build;

  final String label;
  final IconData icon;

  @override
  State<ExportDxfButton> createState() => _ExportDxfButtonState();
}

class _ExportDxfButtonState extends State<ExportDxfButton> {
  bool _making = false;

  Future<void> _make() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final name = widget.project ?? 'Default model (demo)';
      final saved = await DxfAction.save(
        fileName: DxfAction.fileName(widget.member, name),
        build: () => widget.build(name, widget.project == null),
      );
      if (!saved.shared && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('The drawing is saved, but the share sheet did not open'),
            ),
            content: SingleChildScrollView(
              child: SelectableText('${saved.path}\n\n${saved.shareError}'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Close')),
              ),
            ],
          ),
        );
      } else {
        // The drawings' notes are English on purpose - shop drawings in Egypt
        // are English, and the bar notation is Latin either way - so the app
        // says so once, where he exports one, instead of leaving him to find
        // out on paper that goes to a site.
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              '${trf('Saved: {0}', [saved.path])}\n'
              '${pickText(
                'الملاحظات على اللوحات بالإنجليزي زي العُرف.',
                'The notes on the drawings are in English, as the trade expects.',
              )}',
            ),
          ),
        );
      }
    } catch (e) {
      // The words are the only evidence of why the drawing failed on his phone,
      // so they stay on screen until he closes them and can be copied; and when
      // nothing is open, the dialog offers the way to open something.
      if (mounted) {
        // The button stops spinning before the dialog opens: a spinner behind a
        // message reads as work still going on, and the work has stopped.
        setState(() => _making = false);
        await showExportFailure(
          context,
          e,
          title: tr('The drawing could not be made'),
        );
      }
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('DXF shop drawing for this page'),
    icon: _making
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(widget.icon, size: 20),
    onPressed: _making ? null : _make,
  );
}
