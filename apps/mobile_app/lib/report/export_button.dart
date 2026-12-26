import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'report_action.dart';
import 'no_project_dialog.dart';
import '../export_timeout.dart';

/// The export button every screen that has a page of its own carries: one tap
/// builds the page the man is looking at and hands it to the phone's share
/// sheet. The page it sends is the page the set prints, because both call the
/// same report class.
class ExportPdfButton extends StatefulWidget {
  const ExportPdfButton({
    super.key,
    required this.member,
    required this.project,
    required this.build,
    this.label = 'PDF report',
  });

  /// What the file is called: the member, then the project.
  final String member;

  /// The project's own name, or null for the demo model.
  final String? project;

  /// Builds the bytes, exactly as the set would.
  final Future<List<int>> Function(String projectName, bool isDemo) build;

  final String label;

  @override
  State<ExportPdfButton> createState() => _ExportPdfButtonState();
}

class _ExportPdfButtonState extends State<ExportPdfButton> {
  bool _making = false;

  Future<void> _make() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final name = widget.project ?? 'Default model (demo)';
      // The same deadline the DXF button carries: a write that never returns
      // must end in the failure sentence, not in a spinner.
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName(widget.member, name),
        build: () => widget.build(name, widget.project == null),
      ).timeout(exportTimeout);
      if (!saved.shared && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('The file is saved, but the share sheet did not open'),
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
        messenger?.showSnackBar(
          SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
        );
      }
    } catch (e) {
      // A snackbar fades before he can read it or photograph it, and the words
      // are the only evidence of why the report failed on his phone. This stays
      // on screen until he closes it, and when the reason is that no project is
      // open it offers the way to open one.
      if (mounted) {
        // The button stops spinning before the dialog opens: a spinner behind a
        // message reads as work still going on, and the work has stopped.
        setState(() => _making = false);
        await showExportFailure(
          context,
          e,
          title: tr('The report could not be made'),
        );
      }
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('PDF report for this page'),
    icon: _making
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.picture_as_pdf_outlined, size: 20),
    onPressed: _making ? null : _make,
  );
}
