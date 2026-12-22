import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/system/tokens.dart';
import 'report/report_files.dart';

/// What the app has exported, in one list: the name, the date and the size,
/// and a tap that hands the file to the phone's own share sheet.
///
/// It is a convenience and nothing more: the export already leaves the file
/// wherever he sent it. This saves him hunting for it in Files.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<ReportFile>> _files = ReportFiles.list();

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
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        elevation: 0,
        title: Text(
          t('Reports you have made', 'التقارير اللي عملتها'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: t('Refresh', 'تحديث'),
            icon: Icon(Icons.refresh, size: 20, color: p.textSecondary),
            onPressed: () => setState(() => _files = ReportFiles.list()),
          ),
        ],
      ),
      body: FutureBuilder<List<ReportFile>>(
        future: _files,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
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
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12.5,
                    height: 1.5,
                    color: p.textSecondary,
                  ),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: files.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: p.border),
            itemBuilder: (context, i) {
              final f = files[i];
              return ListTile(
                onTap: () => ReportFiles.share(f),
                title: Text(
                  f.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12.5,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '${_date(f.modified)}   ·   ${_size(f.bytes)}',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 11,
                    color: p.textSecondary,
                  ),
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
    );
  }
}
