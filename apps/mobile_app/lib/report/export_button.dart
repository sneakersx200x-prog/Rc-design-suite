import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'report_action.dart';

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
      final path = await ReportAction.save(
        fileName: ReportAction.fileName(widget.member, name),
        build: () => widget.build(name, widget.project == null),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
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
