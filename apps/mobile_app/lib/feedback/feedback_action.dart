// "Report a problem", from the screen it is about.
//
// The sheet says what the report will carry before it is saved: which screen,
// which build, how much of what the screen shows, and whether a picture could
// be taken. Nothing is sent anywhere - the app is offline - so the button saves
// a file and says where the reports page is.
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../app_route.dart';
import '../app_version.dart';
import '../design/sheet_dialog.dart';
import 'app_log.dart';
import 'feedback_capture.dart';
import 'feedback_screen.dart';
import 'feedback_store.dart';

class FeedbackAction extends StatelessWidget {
  const FeedbackAction({
    super.key,
    required this.screen,
    this.subtitle = '',
    this.store,
  });

  /// The screen the report is about, in the app's own words.
  final String screen;
  final String subtitle;

  /// A test's own store; the app opens the phone's folder.
  final FeedbackStore? store;

  @override
  Widget build(BuildContext context) {
    final ar = AppState.instance.language == 'ar';
    return IconButton(
      tooltip: ar ? 'بلغ عن مشكلة' : 'Report a problem',
      icon: const Icon(Icons.flag_outlined, size: 13),
      onPressed: () => showFeedbackSheet(
        context,
        screen: screen,
        subtitle: subtitle,
        store: store,
      ),
    );
  }
}

Future<void> showFeedbackSheet(
  BuildContext context, {
  required String screen,
  String subtitle = '',
  FeedbackStore? store,
}) async {
  final ar = AppState.instance.language == 'ar';
  String t(String en, String arText) => ar ? arText : en;
  final note = TextEditingController();
  final lines = visibleTexts().length;
  final logLines = AppLog.lines.length;
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => SheetDialog(
      title: t('Report a problem', 'بلغ عن مشكلة'),
      body: t(
        'The screen: $screen\n'
            'The build: $installedStamp · $kAppCommit\n'
            'What the screen is showing: $lines lines\n'
            'The log: $logLines lines\n'
            'A picture of the screen, when the phone can take one.\n\n'
            'Nothing is sent from here. The report is saved on the phone and '
            'you export it yourself.',
        'الشاشة: $screen\n'
            'النسخة: $installedStamp · $kAppCommit\n'
            'اللي على الشاشة: $lines سطر\n'
            'اللوج: $logLines سطر\n'
            'وصورة للشاشة لو الموبايل قدر ياخدها.\n\n'
            'مفيش حاجة بتتبعت من هنا. البلاغ بيتحفظ على الموبايل وانت بتصدّره '
            'بنفسك.',
      ),
      field: TextField(
        controller: note,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: t('What went wrong?', 'إيه اللي حصل؟'),
          hintText: t(
            'I typed 250 in the beam width and the screen went blank',
            'كتبت ٢٥٠ في عرض الكمرة والشاشة فضيت',
          ),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
      confirmLabel: t('SAVE REPORT', 'احفظ البلاغ'),
      cancelLabel: t('CANCEL', 'إلغاء'),
      onConfirm: () => Navigator.of(ctx).pop(true),
    ),
  );
  if (saved != true) {
    note.dispose();
    return;
  }
  final text = note.text;
  note.dispose();
  final files = store ?? FeedbackStore();
  final shot = await captureScreenBase64();
  final shotName = shot == null
      ? null
      : 'shot-${DateTime.now().microsecondsSinceEpoch}.b64';
  final entry = await captureReport(
    screen: screen,
    subtitle: subtitle,
    note: text,
    shot: shotName,
  );
  await files.add(entry, shotBase64: shot);
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        t(
          'Report saved. Export it from Reports.',
          'البلاغ اتحفظ. صدّره من شاشة البلاغات.',
        ),
      ),
      action: SnackBarAction(
        label: t('Reports', 'البلاغات'),
        onPressed: () => openFeedbackScreen(context, store: store),
      ),
    ),
  );
}

/// Pushes the reports page. One place, so the snackbar, the settings row and
/// the drawer all open the same screen.
void openFeedbackScreen(BuildContext context, {FeedbackStore? store}) {
  Navigator.of(context)
      .push(appRoute<void>((_) => FeedbackScreen(store: store)));
}
