// The reports page: what the engineers sent, in the order they sent it.
//
// It is the one place a batch leaves the app. The export is two files of the
// same batch - one JSON a program reads, one text a person reads - because the
// work list is made from the JSON and the argument about it is had over the
// text. Both carry the same schema line, so a report found on its own can still
// say which version wrote it.
import 'dart:convert';
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../design/sheet_scaffold.dart';
import '../guide_steps.dart' show guideText;
import '../report/report_action.dart';
import 'feedback_entry.dart';
import 'feedback_store.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, this.store});

  final FeedbackStore? store;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  late final FeedbackStore _store = widget.store ?? FeedbackStore();
  List<FeedbackEntry>? _reports;
  String? _error;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    // After the first frame: the page opens at once and the list arrives, which
    // is the difference between a screen and a screen that looks stuck.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final list = await _store.all();
      if (!mounted) return;
      setState(() => _reports = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  Future<void> _export(List<FeedbackEntry> reports) async {
    setState(() => _exporting = true);
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(RegExp(r'[^0-9]'), '')
        .substring(0, 12);
    String? jsonPath, textPath, failure;
    try {
      final json = await ReportAction.save(
        fileName: 'ASTRUCT-feedback-$stamp.json',
        build: () async => utf8.encode(FeedbackEntry.batchJson(reports)),
        share: false,
        requireProject: false,
      );
      jsonPath = json.path;
      final text = await ReportAction.save(
        fileName: 'ASTRUCT-feedback-$stamp.txt',
        build: () async => utf8.encode(FeedbackEntry.batchText(reports)),
        requireProject: false,
      );
      textPath = text.path;
    } catch (e) {
      failure = '$e';
    }
    if (!mounted) return;
    setState(() => _exporting = false);
    final ar = AppState.instance.language == 'ar';
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          failure != null
              ? (ar ? 'التصدير وقف: $failure' : 'The export stopped: $failure')
              : (ar ? 'اتصدّر: $jsonPath' : 'Exported: $jsonPath\n$textPath'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.62);
    const arabic = ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'];
    TextStyle style(double size, Color colour, {FontWeight? weight}) =>
        TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: arabic,
          fontSize: size,
          height: lineHeight(1.45),
          color: colour,
          fontWeight: weight,
        );
    final reports = _reports;
    return SheetScaffold(
      title: t('Reports', 'البلاغات'),
      subtitle: t(
        'REPORTS / WHAT THE ENGINEERS SENT',
        'البلاغات / اللي المهندسين بعتوه',
      ),
      stateWord: reports == null ? null : '${reports.length}',
      stateColor: scheme.primary,
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Text(
          t(
            'A report is a file on this phone. Nothing was sent anywhere, and '
                'nothing will be: export the batch and send it yourself.',
            'البلاغ ملف على الموبايل. مفيش حاجة اتبعتت ولا هتتبعت: صدّر الدفعة '
                'وابعتها بنفسك.',
          ),
          style: style(10.5, muted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            FilledButton.icon(
              onPressed: reports == null || reports.isEmpty || _exporting
                  ? null
                  : () => _export(reports),
              icon: const Icon(Icons.ios_share, size: 16),
              label: Text(
                _exporting
                    ? t('Exporting…', 'بيصدّر…')
                    : t('Export all', 'صدّر الكل'),
              ),
            ),
            const SizedBox(width: 8),
            Text(kFeedbackSchema, style: style(9, muted)),
          ],
        ),
        const SizedBox(height: 12),
        if (_error != null)
          Text(
            t('The list did not load: $_error', 'القائمة مفتحتش: $_error'),
            style: style(10.5, scheme.error),
          ),
        if (reports != null && reports.isEmpty)
          Text(
            t(
              'No reports yet. The flag in the top bar of any screen makes one.',
              'مفيش بلاغات لسه. علم في شريط أي شاشة بيعمل واحد.',
            ),
            style: style(11, muted),
          ),
        for (final r in reports ?? const <FeedbackEntry>[])
          _reportCard(r, t, style, muted, scheme),
      ],
    );
  }

  Widget _reportCard(
    FeedbackEntry r,
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    final note = r.note;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.screen.isEmpty ? '(no screen)' : r.screen,
                  style: style(12, scheme.onSurface, weight: FontWeight.w700),
                ),
              ),
              // Through guideText: a date and a time beside an Arabic label
              // are exactly the mixed run that reads backwards without it.
              guideText(
                '${r.at.year}-${r.at.month.toString().padLeft(2, '0')}-'
                '${r.at.day.toString().padLeft(2, '0')} '
                '${r.at.hour.toString().padLeft(2, '0')}:'
                '${r.at.minute.toString().padLeft(2, '0')}',
                style(9.5, muted),
              ),
            ],
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: guideText(note, style(11, scheme.onSurface)),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: guideText(
              'v${r.version} (build ${r.build}) · ${r.language} · '
              '${r.shown.length} ${t('lines', 'سطر')}'
              '${r.shot == null ? '' : ' · ${t('picture', 'صورة')}'}',
              style(9.5, muted),
            ),
          ),
        ],
      ),
    );
  }
}
