import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import '../design/sheet_dialog.dart';
import '../design/tokens.dart';
import '../l10n.dart';
import 'open_download.dart';
import 'release_manifest.dart';
import 'release_source.dart';

/// The launch check, and the gate it can put in front of the app.
///
/// It runs once, at launch, and it never holds the app up while it waits: the
/// splash and the home screen are already there when the answer comes back.
/// When the answer is a newer release the gate is modal and has one way out,
/// the download. When there is no answer at all, nothing happens.
class UpdateGate {
  const UpdateGate._();

  /// Asks what the newest release is and shows the gate when this build is
  /// older than it.
  static Future<void> check(GlobalKey<NavigatorState> navigator) async {
    final latest = await latestRelease();
    if (latest == null) return;
    if (!isNewerRelease(latest.version, kAppVersion)) return;
    final context = navigator.currentContext;
    if (context == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateRequiredDialog(release: latest),
    );
  }
}

/// The gate: a newer release is published, and the app does not go past it.
///
/// Not dismissible by the barrier, not dismissible by the back button, and it
/// carries no cancel: he asked for "you must update", so the only action opens
/// the download. The build on the phone is printed beside the build it wants,
/// so a screenshot of this screen says which one he is running.
class UpdateRequiredDialog extends StatefulWidget {
  const UpdateRequiredDialog({super.key, required this.release});

  final ReleaseInfo release;

  @override
  State<UpdateRequiredDialog> createState() => _UpdateRequiredDialogState();
}

class _UpdateRequiredDialogState extends State<UpdateRequiredDialog> {
  /// Set when the hand-off failed, and the link is printed instead.
  bool _handOffFailed = false;

  Future<void> _download() async {
    final opened = await openDownload(widget.release.downloadUrl);
    if (!mounted || opened) return;
    setState(() => _handOffFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    return SheetDialog(
      title: tr('Update required'),
      body: tr('A newer release is published.'),
      field: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One row per build, label on the reader's side and the number on the
          // other, so neither language has to reorder a sentence to compare
          // them. The spaces inside the installed build are non-breaking: a
          // line that stopped at "v1.12.3" and started again at "(build 13)"
          // would read as two different builds.
          _buildRow(
            tr('Installed'),
            'v$kAppVersion\u00A0(build\u00A0$kAppBuild)',
          ),
          const SizedBox(height: 8),
          _buildRow(tr('Newest release'), 'v${widget.release.version}'),
          if (_handOffFailed) ..._link(),
        ],
      ),
      confirmOnly: true,
      confirmLabel: tr('DOWNLOAD UPDATE'),
      onConfirm: _download,
    );
  }

  Widget _buildRow(String label, String value) => Row(
    children: [
      Text(label, style: _labelStyle),
      const Spacer(),
      Text(sym(value), style: _valueStyle),
    ],
  );

  List<Widget> _link() => [
    const SizedBox(height: 16),
    Text(tr('The link, if the browser did not open:'), style: _labelStyle),
    const SizedBox(height: 6),
    // A link is read left to right in either language, and both of its lines
    // start at the same edge: an Arabic paragraph direction wrapped the second
    // line into the middle of the card.
    Directionality(
      textDirection: TextDirection.ltr,
      child: SelectableText(
        widget.release.downloadUrl,
        textAlign: TextAlign.start,
        style: _valueStyle,
      ),
    ),
  ];

  TextStyle get _labelStyle => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['NotoSansArabic'],
    fontSize: 11,
    color: Sheet.p.muted,
  );

  TextStyle get _valueStyle => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['NotoSansArabic'],
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Sheet.p.ink,
  );
}
