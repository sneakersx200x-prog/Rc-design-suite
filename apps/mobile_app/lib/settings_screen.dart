import 'package:material_ui/material_ui.dart';

import 'aggregate_engine.dart' show kDefaultKind, kDefaultNominalMaxMm;
import 'app_state.dart';
import 'error_log_screen.dart';
import 'reports_screen.dart';
import 'ownership.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';
import 'app_route.dart';
import 'app_version.dart';
import 'update/check_log.dart';
import 'update/install_apk.dart';
import 'update/release_check.dart';
import 'update/release_manifest.dart';

// Settings. Nothing here is needed to design: the workbook is a comparison,
// not a dependency, and it is offered here rather than on the home screen so
// the app never reads as a reader of his file.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.readLastCheck});

  /// Where the one-line record of the last update check comes from. The default
  /// is the file the app and the background alarm both write; a test passes its
  /// own, so a recorded screen does not depend on a real cache folder.
  final Future<LastCheck?> Function()? readLastCheck;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return SheetScaffold(
      title: t('Settings', 'الإعدادات'),
      subtitle: t('SETTINGS / LANGUAGE AND THEME', 'الإعدادات / اللغة والمظهر'),
      // Nothing on this screen is computed, so the bar carries no verdict.
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Text(
          t('LANGUAGE AND THEME', 'اللغة والمظهر'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            letterSpacing: 2.0,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        _ChoiceRow<String>(
          label: t('Language', 'اللغة'),
          value: AppState.instance.language,
          options: const ['en', 'ar'],
          text: (v) => v == 'ar' ? 'العربية' : 'English',
          onChanged: (v) {
            // No flush: a setting of the app is not an edit to his building,
            // and writing the whole project on the frame the words or the
            // colours change is the delay this screen was reported for.
            AppState.instance.setLanguage(v);
          },
        ),
        const SizedBox(height: 8),
        // The report's language is his choice and not the interface's: an
        // Arabic app that can only print Arabic sheets is the same defect the
        // other way round. It is stored in the app's settings file, so the
        // choice outlives the session.
        _ChoiceRow<String>(
          label: t('Report language', 'لغة التقرير'),
          value: AppState.instance.documentLanguage,
          options: const ['ar', 'en'],
          text: (v) => v == 'ar' ? 'العربية' : 'English',
          onChanged: (v) {
            // No flush: a setting of the app is not an edit to his building,
            // and writing the whole project on the frame the words or the
            // colours change is the delay this screen was reported for.
            AppState.instance.setDocumentLanguage(v);
          },
        ),
        const SizedBox(height: 8),
        _ChoiceRow<String>(
          label: t('Theme', 'المظهر'),
          value: AppState.instance.themeMode,
          options: const ['dark', 'light', 'system'],
          text: (v) => switch (v) {
            'light' => t('Light', 'فاتح'),
            'system' => t('System', 'حسب النظام'),
            _ => t('Dark', 'غامق'),
          },
          onChanged: (v) {
            // No flush: a setting of the app is not an edit to his building,
            // and writing the whole project on the frame the words or the
            // colours change is the delay this screen was reported for.
            AppState.instance.setThemeMode(v);
          },
        ),
        const SizedBox(height: 24),
        Text(
          t('AGGREGATE', 'الركام'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            letterSpacing: 2.0,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        const AggregateSettings(),
        const SizedBox(height: 24),
        // The record of what failed. A row, not a hidden file: when he says the
        // app broke, this is where the answer is.
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bug_report_outlined),
          title: Text(t('Last faults', 'آخر الأعطال'), style: Type.body(p)),
          subtitle: Text(
            t(
              'What failed, where, and when. Nothing leaves the phone.',
              'إيه اللي وقع وفين وامتى. مفيش حاجة بتطلع من الموبايل.',
            ),
            style: Type.caption(p),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            appRoute<void>((_) => const ErrorLogScreen()),
          ),
        ),
        const SizedBox(height: Space.lg),
        Text(
          t('COMPARE AGAINST A WORKBOOK', 'المقارنة مع ملف إكسل'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            letterSpacing: 2.0,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'The app designs on its own and needs no file. Opening a workbook here is optional and is for checking only: his sheet\'s stored values are shown beside the app\'s numbers so a difference can be seen. Nothing on any design screen reads from it.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 11.5,
            height: 1.45,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        const SizedBox(height: 26),
        GestureDetector(
          onTap: () =>
              Navigator.of(context)
                  .push(appRoute<void>((_) => const ReportsScreen())),
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t('Reports you have made', 'التقارير اللي عملتها'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12.5,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          t('ABOUT', 'عن التطبيق'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            letterSpacing: 2.0,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        // Android will not show the update notification once the permission
        // has been refused, and it cannot be asked for twice. The line says
        // where the signal went instead of leaving him to wonder why it never
        // came.
        _NotificationNotice(t: t),
        // What the last check found, and when. A notice that never arrives
        // with nothing written anywhere is the one failure he cannot even
        // describe, so the app keeps one line and shows it here.
        _LastCheckLine(t: t, read: readLastCheck ?? CheckLog.read),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () =>
              Navigator.of(context)
                  .push(appRoute<void>((_) => const AboutScreen())),
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t('Ownership and authorship', 'حقوق الملكية والتطوير'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 12.5,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const OwnershipNotice(compact: true),
      ],
    );
  }
}

/// A line that appears only when notifications are switched off for this app.
///
/// The question is asked once, when the line is first built, and the answer is
/// kept. It used to be asked from `build`, so every rebuild of this screen - a
/// language switch, a theme switch, a tap on any choice above it - opened a
/// platform channel and started a three second timeout again, on the frame he
/// was waiting for.
class _NotificationNotice extends StatefulWidget {
  const _NotificationNotice({required this.t});

  final String Function(String, String) t;

  @override
  State<_NotificationNotice> createState() => _NotificationNoticeState();
}

class _NotificationNoticeState extends State<_NotificationNotice> {
  late final Future<bool> _enabled = notificationsEnabled();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final t = widget.t;
    return FutureBuilder<bool>(
      future: _enabled,
      builder: (context, snapshot) {
        if (snapshot.data != false) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            t(
              'Notifications are off: the app will tell you here when there is an update.',
              'الإشعارات مقفولة: هنقولك جوه التطبيق لما يبقى فيه تحديث.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.5,
              color: p.textSecondary,
            ),
          ),
        );
      },
    );
  }
}

/// The last update check, in one line: what it found or why it found nothing.
class _LastCheckLine extends StatelessWidget {
  const _LastCheckLine({required this.t, required this.read});

  final String Function(String, String) t;
  final Future<LastCheck?> Function() read;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return FutureBuilder<LastCheck?>(
      future: read(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _sentence(snapshot.data),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.5,
              color: p.textSecondary,
            ),
          ),
        );
      },
    );
  }

  String _sentence(LastCheck? last) {
    if (last == null) {
      return t('Update check: not run yet', 'فحص التحديث: لسه ما اتعملش');
    }
    // The clock is two numbers and a colon: it reads left to right on its own,
    // and isolating it here put the separator hard against it.
    final clock =
        '${last.at.hour.toString().padLeft(2, '0')}:'
        '${last.at.minute.toString().padLeft(2, '0')}';
    if (last.ok) {
      // The version is fenced so it keeps its own left-to-right shape inside an
      // Arabic line: without the fence the separators beside it reorder the
      // whole line.
      // The line is the state, not the log. Two states, and the number each of
      // them prints is the one that belongs to it: up to date names the build he
      // is running - from the same expression the footer prints, so the two can
      // never disagree - and a published update names the release, because that
      // is the news.
      final published = last.version ?? '';
      // The build counts here too: Settings must not say he is on the newest
      // version when a later build of the same version is published.
      final newer = isNewerRelease(
        published,
        kAppVersion,
        latestBuild: parseBuild(published),
        installedBuild: kAppBuild,
      );
      final version = newer
          ? '\u2066v${published.isEmpty ? '?' : published}\u2069'
          : '\u2066$installedStamp\u2069';
      final template = newer
          ? t(
              'A new version is published · {0} · {1}',
              'فيه إصدار جديد · {0} · الساعة {1}',
            )
          : t(
              'You are on the newest version · {0} · {1}',
              'أنت على أحدث إصدار · {0} · الساعة {1}',
            );
      return template.replaceAll('{0}', version).replaceAll('{1}', clock);
    }
    return t(
      'Update check: failed · {0} · {1}',
      'فحص التحديث: فشل · {0} · الساعة {1}',
    ).replaceAll('{0}', _reason(last.failure)).replaceAll('{1}', clock);
  }

  String _reason(String? failure) {
    switch (failure) {
      case CheckFailure.noNetwork:
        return t('no connection', 'مفيش اتصال بالنت');
      case CheckFailure.timeout:
        return t('no answer in time', 'مفيش رد في الوقت');
      case CheckFailure.notFound:
        return t('the release is not there', 'الإصدار مش موجود');
      case CheckFailure.server:
        return t('the server answered with an error', 'السيرفر رد بخطأ');
      case CheckFailure.malformed:
        return t('an answer it could not read', 'الرد مش مقروء');
      case CheckFailure.unsupported:
        return t('not supported on this platform', 'مش مدعوم على المنصة دي');
      case CheckFailure.noVersion:
        return t(
          'it could not read its own version',
          'مش قادر يقرأ إصدار التطبيق',
        );
      default:
        return t('an unknown reason', 'سبب غير معروف');
    }
  }
}

/// One settings row: the current choice, tapped to move to the next. It writes
/// through AppState, which is the project on disk, so the choice survives a
/// restart.
class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.value,
    required this.options,
    required this.text,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T) text;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 12.5,
              color: Palette.of(Theme.of(context).brightness).textPrimary,
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            final i = options.indexOf(value);
            onChanged(options[(i + 1) % options.length]);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: Palette.of(Theme.of(context).brightness).border,
              ),
              color: Palette.of(Theme.of(context).brightness).surfaceAlt,
            ),
            child: Text(
              text(value),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Palette.of(Theme.of(context).brightness).textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The aggregate the project pours: its nominal maximum size and its type.
///
/// The code prints no list of nominal sizes - the aggregate clause hands
/// grading to م.ق.م ١١٠٩ and prints no grade itself - so the size is typed and
/// the app never offers a list it made up. The type is one of the three the
/// fire tables separate, and only the slab table separates them (جدول ٢-٢٥،
/// ص.٢-٣٩). Both values are the ones the aggregate screen reads, so the
/// project has one answer and not two.
class AggregateSettings extends StatefulWidget {
  const AggregateSettings({super.key});

  @override
  State<AggregateSettings> createState() => _AggregateSettingsState();
}

class _AggregateSettingsState extends State<AggregateSettings> {
  late final TextEditingController _size = TextEditingController(
    text: _fmt(
      AppState.instance.number(
        'aggregate',
        'nominalMaxMm',
        kDefaultNominalMaxMm,
      ),
    ),
  );
  late String _kind = AppState.instance.text(
    'aggregate',
    'kind',
    kDefaultKind.name,
  );
  late bool _sizeConfirmed =
      AppState.instance.text('aggregate', 'sizeConfirmed', 'false') == 'true';

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  void _saveSize(String raw) {
    final v = double.tryParse(raw.trim());
    if (v == null || v <= 0) return;
    AppState.instance.touch('aggregate', 'nominalMaxMm', v);
    AppState.instance.touch('aggregate', 'sizeConfirmed', 'true');
    setState(() => _sizeConfirmed = true);
  }

  void _saveKind(String kind) {
    AppState.instance.touch('aggregate', 'kind', kind);
    AppState.instance.touch('aggregate', 'kindConfirmed', 'true');
    setState(() => _kind = kind);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    const label = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: ['NotoSansArabic'],
      fontSize: 12.5,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t('Nominal maximum size (mm)', 'أكبر مقاس اسمي (مم)'),
                style: label.copyWith(color: p.textPrimary),
              ),
            ),
            SizedBox(
              width: 86,
              child: TextField(
                key: const ValueKey('settings-aggregate-size'),
                controller: _size,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: label.copyWith(color: p.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                onSubmitted: _saveSize,
                onChanged: _saveSize,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _sizeConfirmed
              ? t(
                  'Typed by you — the code prints no size grades.',
                  'مكتوب منك — الكود مبيديش درجات مقاسات.',
                )
              : t(
                  'Default 20 mm — not yours until you type one.',
                  'افتراضي ٢٠ مم — مش اختيارك لحد ما تكتب مقاس.',
                ),
          style: label.copyWith(fontSize: 11, color: p.textSecondary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                t('Aggregate type', 'نوع الركام'),
                style: label.copyWith(color: p.textPrimary),
              ),
            ),
            GestureDetector(
              onTap: () {
                const order = ['carbonate', 'siliceous', 'mediumWeight'];
                final i = order.indexOf(_kind);
                _saveKind(order[(i + 1) % order.length]);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.border),
                  color: p.surfaceAlt,
                ),
                child: Text(switch (_kind) {
                  'siliceous' => t('Siliceous', 'سيليسي'),
                  'mediumWeight' => t('Medium weight', 'متوسط الوزن'),
                  _ => t('Carbonate (crushed)', 'كربوناتي (مكسر)'),
                }, style: label.copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          t(
            'The type changes one requirement only: the slab fire table (٢-٢٥، ص.٢-٣٩).',
            'النوع بيفرّق في اشتراط واحد: جدول حريق البلاطات (٢-٢٥، ص.٢-٣٩).',
          ),
          style: label.copyWith(fontSize: 11, color: p.textSecondary),
        ),
      ],
    );
  }
}
