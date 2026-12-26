import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'diagnostics/crash_log.dart';

/// The last failures the app caught.
///
/// He said "there are faults" and there was nothing to read: a screen that
/// failed showed a sentence and the reason was gone. This is the record - what
/// failed, where, and when - so a fault can be described instead of remembered.
/// It reads the phone's own file and the failures of this session together, and
/// it offers to empty it, because a trail that cannot be cleared is a trail
/// nobody trusts.
class ErrorLogScreen extends StatefulWidget {
  const ErrorLogScreen({super.key, this.read});

  /// Where the file is read from. A test passes its own.
  final Future<List<String>> Function()? read;

  @override
  State<ErrorLogScreen> createState() => _ErrorLogScreenState();
}

class _ErrorLogScreenState extends State<ErrorLogScreen> {
  late Future<List<String>> _lines = (widget.read ?? CrashLog.read)();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return SheetScaffold(
      title: t('Last faults', 'آخر الأعطال'),
      subtitle: t(
        'FAULTS / WHAT FAILED AND WHERE',
        'الأعطال / إيه اللي وقع وفين',
      ),
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      actions: [
        IconButton(
          tooltip: t('Clear', 'امسح'),
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            await CrashLog.clear();
            if (!mounted) return;
            setState(() => _lines = (widget.read ?? CrashLog.read)());
          },
        ),
      ],
      children: [
        Text(
          t(
            'The app writes down a failure instead of losing it. Nothing here '
                'is sent anywhere.',
            'التطبيق بيكتب العطل بدل ما يضيعه. مفيش حاجة هنا بتتبعت لأي مكان.',
          ),
          style: Type.caption(p),
        ),
        const SizedBox(height: Space.md),
        FutureBuilder<List<String>>(
          future: _lines,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Text(t('Reading...', 'بيقرا...'), style: Type.caption(p));
            }
            // A read that failed is not an empty log. The two read the same on
            // screen unless the failure says so, and "no faults recorded" is
            // the one answer a broken reader must not give.
            if (snapshot.hasError) {
              return Text(
                t(
                  'The fault log could not be read. Try again; if it keeps '
                      'failing, the log file itself is the thing to look at.',
                  'سجل الأعطال مقدرش يتقرا. جرّب تاني؛ ولو فضل يفشل، '
                      'فملف السجل نفسه هو اللي محتاج نظرة.',
                ),
                style: Type.caption(p),
              );
            }
            final lines = snapshot.data ?? const <String>[];
            if (lines.isEmpty) {
              return Text(
                t('No faults recorded.', 'مفيش أعطال متسجلة.'),
                style: Type.body(p),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in lines.reversed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Text(
                      line,
                      style: Type.caption(p).copyWith(height: 1.4),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
