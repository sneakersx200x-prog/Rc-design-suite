import 'dart:io';

import 'design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_body_scaffold.dart';
import 'design/system/tokens.dart';
import 'report/report_action.dart';
import 'report/report_files.dart';
import 'report/set_for_app.dart';
import 'l10n.dart';

/// What the app has exported, in one list: the name, the date and the size,
/// and a tap that hands the file to the phone's own share sheet.
///
/// It is a convenience and nothing more: the export already leaves the file
/// wherever he sent it. This saves him hunting for it in Files.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, this.root, this.initial});

  /// Where the exported files live. The app leaves it null and the platform
  /// answers; a test passes a directory it owns.
  final Directory? root;

  /// Seeds the first frame so a render does not wait on the disk. The real list
  /// replaces it as soon as the folder answers.
  final List<ReportFile>? initial;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<ReportFile>> _files = widget.initial != null
      ? Future.value(widget.initial)
      : ReportFiles.list(root: widget.root);
  bool _making = false;

  /// The whole set for the project that is open, from the app's own engines.
  /// This is the module's own product: the per-screen buttons export one sheet,
  /// this exports the floor.
  Future<void> _makeSet() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final saved = await ReportAction.save(
        fileName: appSetFileName(),
        build: () => appSet().build(),
      );
      if (!saved.shared && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('The set is saved, but the share sheet did not open'),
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
          SnackBar(content: Text('Saved: ${saved.path}')),
        );
      }
      if (mounted) {
        setState(() => _files = ReportFiles.list(root: widget.root));
      }
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr('The set could not be made')),
            content: SingleChildScrollView(child: SelectableText('$e')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Close')),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  String _date(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
  }

  String _size(int bytes) => bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).round()} kB';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return SheetBodyScaffold(
      title: t('Reports you have made', 'التقارير اللي عملتها'),
      subtitle: t(
        'REPORTS / WHAT THIS PROJECT HAS EXPORTED',
        'التقارير / اللي المشروع ده صدّره',
      ),
      // The list says what was exported; it grades nothing.
      actions: [
        IconButton(
          tooltip: t('Refresh', 'تحديث'),
          icon: const Icon(Icons.refresh, size: 20),
          onPressed: () =>
              setState(() => _files = ReportFiles.list(root: widget.root)),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _making ? null : _makeSet,
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  foregroundColor: p.surface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _making ? tr('Making the set…') : tr('MAKE THE FULL SET'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: track(0.6),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ReportFile>>(
              future: _files,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                // A failed read is not an empty folder. Without this the
                // screen said "no reports yet" over a directory it could not
                // open, which is a wrong answer, not a missing one.
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        t(
                          'The reports folder could not be read. Try again; if '
                              'it keeps failing, the app cannot reach its own '
                              'storage.',
                          'مجلد التقارير مقدرش يتقرا. جرّب تاني؛ ولو فضل يفشل، '
                              'يبقى التطبيق مش واصل لتخزينه.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: lineHeight(1.5),
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  );
                }
                final files = snap.data ?? const <ReportFile>[];
                if (files.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        t(
                          'No reports yet. The PDF button on any screen puts one here.',
                          'مفيش تقارير لسه. زرار الـ PDF في أي شاشة بيحط واحد هنا.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: lineHeight(1.5),
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: files.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: p.border),
                  itemBuilder: (context, i) {
                    final f = files[i];
                    return ListTile(
                      onTap: () => ReportFiles.share(f),
                      title: Text(
                        f.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                      ),
                      subtitle: Text(
                        '${_date(f.modified)}   ·   ${_size(f.bytes)}',
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                      trailing: Icon(
                        Icons.ios_share,
                        size: 18,
                        color: p.textSecondary,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
