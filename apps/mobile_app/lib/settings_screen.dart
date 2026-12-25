import 'package:flutter/foundation.dart' show kReleaseMode;

import 'package:material_ui/material_ui.dart';

import 'package:engineering_core/engineering_core.dart'
    show BrickType, MixInputs, MortarMix;

import 'aggregate_engine.dart' show kDefaultKind, kDefaultNominalMaxMm;
import 'materials/material_inputs.dart';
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
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: AppState.instance.revision,
    builder: (context, _, _) => _settings(context),
  );

  // The visible choices still follow changes that do not repaint the palette,
  // such as choosing a different report language or the current system theme.
  Widget _settings(BuildContext context) {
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
          onTap: () =>
              Navigator.of(context)
                  .push(appRoute<void>((_) => const ErrorLogScreen())),
        ),
        const SizedBox(height: Space.lg),
        Text(
          t('MATERIALS', 'المواد'),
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
        const MaterialsSettings(),
        const SizedBox(height: 24),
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
/// One setting, cycled by a tap - and it says so on the frame of the tap.
///
/// The switch itself is not cheap: changing the language or the theme rebuilds
/// the tree from the root (821 widgets for the language, 1120 for the theme, and
/// the first frame after the tap costs 111 ms and 118 ms). Measured from the
/// thumb, that is a tap that shows nothing for a tenth of a second or more, and
/// he reads it as a hang - "it does change, but after a while".
///
/// So the control paints its own answer first: the chip turns to the value it is
/// moving to, dimmed, on the frame of the tap, and the switch itself is applied
/// on the next frame. The wait is the same; what the thumb sees is not.
class _ChoiceRow<T> extends StatefulWidget {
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
  State<_ChoiceRow<T>> createState() => _ChoiceRowState<T>();
}

class _ChoiceRowState<T> extends State<_ChoiceRow<T>> {
  /// The value the reader just asked for, until the switch lands.
  T? _pending;

  /// Holds the answer the tap paints, so a golden can record it.
  ///
  /// In a running app this state lasts one frame: the switch lands on the next
  /// one. A photograph of it would race that frame, so a held build paints the
  /// answer and stops before the switch, and the golden sees exactly what the
  /// thumb sees.
  ///
  /// Compiled in only with `--dart-define=PENDING_CHOICE=true`, and never in a
  /// release build: a switch that never finishes is not something a phone should
  /// be able to run.
  static const bool holdPending =
      !kReleaseMode && bool.fromEnvironment('PENDING_CHOICE');

  void _tap() {
    if (_pending != null) return;
    final i = widget.options.indexOf(widget.value);
    final next = widget.options[(i + 1) % widget.options.length];
    // This frame: the chip answers, in the value it is moving to.
    setState(() => _pending = next);
    // A held build stops here: the answer is the whole of what it shows.
    if (holdPending) return;
    // The next frame: the switch, which is the expensive part.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onChanged(next);
      if (mounted) setState(() => _pending = null);
    });
  }

  @override
  void didUpdateWidget(_ChoiceRow<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_pending == widget.value) _pending = null;
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final pending = _pending;
    final shown = pending ?? widget.value;
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 12.5,
              color: p.textPrimary,
            ),
          ),
        ),
        GestureDetector(
          onTap: _tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: pending == null
                    ? p.border
                    : p.brand.withValues(alpha: 0.6),
              ),
              color: p.surfaceAlt,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.text(shown),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pending == null
                        ? p.textPrimary
                        : p.textPrimary.withValues(alpha: 0.55),
                  ),
                ),
                if (pending != null) ...[
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: p.brand.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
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
                  'افتراضي 20 مم — مش اختيارك لحد ما تكتب مقاس.',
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
            'The type changes one requirement only: the slab fire table (2-25، ص.2-39).',
            'النوع بيفرق في اشتراط واحد: جدول حريق البلاطات (2-25، ص.2-39).',
          ),
          style: label.copyWith(fontSize: 11, color: p.textSecondary),
        ),
      ],
    );
  }
}

/// One editable number on the materials block: where it lives in the project,
/// what to call it, and how to read and write it on [MaterialInputs].
typedef _NumField = ({
  String key,
  String en,
  String ar,
  bool mix,
  double Function(MaterialInputs) read,
  MaterialInputs Function(MaterialInputs, double) write,
});

/// The numbers the four material cards are computed from.
///
/// Every one of them is a cell of `b501t1d4c_gk-fix.xlsx`: the openings
/// percentage, the two brick types, the waste and the mix block are his file's
/// own values, so a project that has never been edited shows his numbers and
/// nothing is asked before the cards have something to print. The moment one is
/// changed it is written into the project under the `materials` module; the
/// button at the end puts the project back on the sheet by removing what was
/// written. Both directions reach the cards on the project page, because the
/// cards read the project and this screen writes to it.
class MaterialsSettings extends StatefulWidget {
  const MaterialsSettings({super.key});

  @override
  State<MaterialsSettings> createState() => _MaterialsSettingsState();
}

class _MaterialsSettingsState extends State<MaterialsSettings> {
  late MaterialInputs _v;
  final Map<String, TextEditingController> _c = {};

  static const List<_NumField> _walls = [
    (
      key: MaterialInputs.openingsKey,
      en: 'Openings in walls (%)',
      ar: 'فتحات الحوائط (%)',
      mix: false,
      read: _readOpenings,
      write: _writeOpenings,
    ),
    (
      key: MaterialInputs.externalThicknessKey,
      en: 'External wall thickness (mm)',
      ar: 'سُمك الحوائط الخارجية (مم)',
      mix: false,
      read: _readExtThickness,
      write: _writeExtThickness,
    ),
    (
      key: MaterialInputs.internalThicknessKey,
      en: 'Internal wall thickness (mm)',
      ar: 'سُمك الحوائط الداخلية (مم)',
      mix: false,
      read: _readIntThickness,
      write: _writeIntThickness,
    ),
    (
      key: MaterialInputs.wallHeightKey,
      en: 'Wall height (m)',
      ar: 'ارتفاع الحائط (م)',
      mix: false,
      read: _readWallHeight,
      write: _writeWallHeight,
    ),
    (
      key: MaterialInputs.internalLengthKey,
      en: 'Internal wall length (m per m²)',
      ar: 'طول الحوائط الداخلية (م لكل م²)',
      mix: false,
      read: _readIntLength,
      write: _writeIntLength,
    ),
    (
      key: MaterialInputs.plasterKey,
      en: 'Plaster thickness (mm)',
      ar: 'سُمك المحارة (مم)',
      mix: false,
      read: _readPlaster,
      write: _writePlaster,
    ),
    (
      key: MaterialInputs.floorMortarKey,
      en: 'Floor mortar (mm)',
      ar: 'مونة الأرضيات (مم)',
      mix: false,
      read: _readFloorMortar,
      write: _writeFloorMortar,
    ),
    (
      key: MaterialInputs.sandFillKey,
      en: 'Sand fill under floors (mm)',
      ar: 'ردم رملي تحت الأرضيات (مم)',
      mix: false,
      read: _readSandFill,
      write: _writeSandFill,
    ),
  ];

  static const List<_NumField> _bricks = [
    (
      key: MaterialInputs.brickWasteKey,
      en: 'Brick waste (%)',
      ar: 'هالك الطوب (%)',
      mix: false,
      read: _readWaste,
      write: _writeWaste,
    ),
  ];

  static const List<_NumField> _mixFields = [
    (
      key: 'mix.fcuMpa',
      en: 'Concrete fcu (MPa)',
      ar: 'مقاومة الخرسانة fcu (ميجا باسكال)',
      mix: true,
      read: _readFcu,
      write: _writeFcu,
    ),
    (
      key: 'mix.maxAggregateMm',
      en: 'Largest aggregate (mm)',
      ar: 'أكبر مقاس ركام (مم)',
      mix: true,
      read: _readMaxAgg,
      write: _writeMaxAgg,
    ),
    (
      key: 'mix.sandPercent',
      en: 'Sand share of aggregate (%)',
      ar: 'نسبة الرمل من الركام (%)',
      mix: true,
      read: _readSandPercent,
      write: _writeSandPercent,
    ),
    (
      key: 'mix.minCementKgM3',
      en: 'Least cement (kg/m³)',
      ar: 'أقل أسمنت (كجم/م³)',
      mix: true,
      read: _readMinCement,
      write: _writeMinCement,
    ),
  ];

  static List<_NumField> get _numbers => [..._walls, ..._bricks, ..._mixFields];

  // Read and write, one pair per field, so the table above stays readable.
  static double _readOpenings(MaterialInputs v) => v.openingsPercent;
  static MaterialInputs _writeOpenings(MaterialInputs v, double x) =>
      v.copyWith(openingsPercent: x);
  static double _readExtThickness(MaterialInputs v) => v.externalThicknessMm;
  static MaterialInputs _writeExtThickness(MaterialInputs v, double x) =>
      v.copyWith(externalThicknessMm: x);
  static double _readIntThickness(MaterialInputs v) => v.internalThicknessMm;
  static MaterialInputs _writeIntThickness(MaterialInputs v, double x) =>
      v.copyWith(internalThicknessMm: x);
  static double _readWallHeight(MaterialInputs v) => v.wallHeightM;
  static MaterialInputs _writeWallHeight(MaterialInputs v, double x) =>
      v.copyWith(wallHeightM: x);
  static double _readIntLength(MaterialInputs v) => v.internalWallLengthPerM2;
  static MaterialInputs _writeIntLength(MaterialInputs v, double x) =>
      v.copyWith(internalWallLengthPerM2: x);
  static double _readPlaster(MaterialInputs v) => v.plasterThicknessMm;
  static MaterialInputs _writePlaster(MaterialInputs v, double x) =>
      v.copyWith(plasterThicknessMm: x);
  static double _readFloorMortar(MaterialInputs v) => v.floorMortarThicknessMm;
  static MaterialInputs _writeFloorMortar(MaterialInputs v, double x) =>
      v.copyWith(floorMortarThicknessMm: x);
  static double _readSandFill(MaterialInputs v) => v.sandFillThicknessMm;
  static MaterialInputs _writeSandFill(MaterialInputs v, double x) =>
      v.copyWith(sandFillThicknessMm: x);
  static double _readWaste(MaterialInputs v) => v.brickWastePercent;
  static MaterialInputs _writeWaste(MaterialInputs v, double x) =>
      v.copyWith(brickWastePercent: x);
  static double _readFcu(MaterialInputs v) => v.mix.fcuMpa;
  static MaterialInputs _writeFcu(MaterialInputs v, double x) =>
      v.copyWith(mix: _mixWith(v.mix, fcuMpa: x));
  static double _readMaxAgg(MaterialInputs v) => v.mix.maxAggregateMm;
  static MaterialInputs _writeMaxAgg(MaterialInputs v, double x) =>
      v.copyWith(mix: _mixWith(v.mix, maxAggregateMm: x));
  static double _readSandPercent(MaterialInputs v) => v.mix.sandPercent;
  static MaterialInputs _writeSandPercent(MaterialInputs v, double x) =>
      v.copyWith(mix: _mixWith(v.mix, sandPercent: x));
  static double _readMinCement(MaterialInputs v) => v.mix.minCementKgM3;
  static MaterialInputs _writeMinCement(MaterialInputs v, double x) =>
      v.copyWith(mix: _mixWith(v.mix, minCementKgM3: x));

  /// [MixInputs] has no copyWith of its own; the block is small enough that the
  /// fields this screen does not edit are simply carried through.
  static MixInputs _mixWith(
    MixInputs m, {
    double? fcuMpa,
    double? maxAggregateMm,
    double? sandPercent,
    double? minCementKgM3,
  }) => MixInputs(
    fcuMpa: fcuMpa ?? m.fcuMpa,
    slump: m.slump,
    maxAggregateMm: maxAggregateMm ?? m.maxAggregateMm,
    stdDeviationMpa: m.stdDeviationMpa,
    sandPercent: sandPercent ?? m.sandPercent,
    minCementKgM3: minCementKgM3 ?? m.minCementKgM3,
    sgCement: m.sgCement,
    sgSand: m.sgSand,
    sgGravel: m.sgGravel,
    sandBulkKgM3: m.sandBulkKgM3,
    gravelBulkKgM3: m.gravelBulkKgM3,
    airPercent: m.airPercent,
    k: m.k,
    maxWaterCement: m.maxWaterCement,
    admixturePercent: m.admixturePercent,
  );

  static String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    final s = v.toStringAsFixed(3);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void initState() {
    super.initState();
    _v = MaterialInputs.of(AppState.instance.project);
    for (final f in _numbers) {
      _c[f.key] = TextEditingController(text: _fmt(f.read(_v)));
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The project page is built above this route and repaints on the app's
  /// revision, so a change here reaches the cards only after it is bumped.
  void _bump() => AppState.instance.revision.value++;

  void _saveNumber(_NumField f, String raw) {
    final x = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (x == null || x.isNaN || x < 0 || x.isInfinite) return;
    final next = f.write(_v, x);
    setState(() => _v = next);
    if (AppState.instance.project == null) return;
    if (f.mix) {
      AppState.instance.touch(
        MaterialInputs.module,
        MaterialInputs.mixKey,
        MaterialInputs.mixToMap(next.mix),
      );
    } else {
      AppState.instance.touch(MaterialInputs.module, f.key, f.read(next));
    }
    _bump();
  }

  void _saveBrick({required bool external, required BrickType b}) {
    setState(() {
      _v = external
          ? _v.copyWith(externalBrick: b)
          : _v.copyWith(internalBrick: b);
    });
    if (AppState.instance.project == null) return;
    AppState.instance.touch(
      MaterialInputs.module,
      external
          ? MaterialInputs.externalBrickKey
          : MaterialInputs.internalBrickKey,
      b.name,
    );
    _bump();
  }

  void _saveMortar({required bool masonry, required MortarMix m}) {
    setState(() {
      _v = masonry
          ? _v.copyWith(masonryMortar: m)
          : _v.copyWith(plasterMortar: m);
    });
    if (AppState.instance.project == null) return;
    AppState.instance.touch(
      MaterialInputs.module,
      masonry
          ? MaterialInputs.masonryMortarKey
          : MaterialInputs.plasterMortarKey,
      m.label,
    );
    _bump();
  }

  /// Back to his file: the keys this screen owns are removed from the project,
  /// so the cards read the sheet again rather than a copy of it.
  void _restore() {
    final p = AppState.instance.project;
    if (p != null) {
      MaterialInputs.restoreSheetValues(p);
      AppState.instance.store.saveSoon(p);
      _bump();
    }
    setState(() {
      _v = MaterialInputs.of(p);
      for (final f in _numbers) {
        _c[f.key]!.text = _fmt(f.read(_v));
      }
    });
  }

  String _brickName(BrickType b, bool ar) {
    final parts = b.name.split('|');
    return (ar && parts.length > 1 ? parts[1] : parts[0]).trim();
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
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 10,
          letterSpacing: 1.6,
          fontWeight: FontWeight.w700,
          color: p.textSecondary,
        ),
      ),
    );
    Widget numberRow(_NumField f) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              t(f.en, f.ar),
              style: label.copyWith(color: p.textPrimary),
            ),
          ),
          SizedBox(
            width: 86,
            child: TextField(
              key: ValueKey('settings-material-${f.key}'),
              controller: _c[f.key],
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
              onSubmitted: (v) => _saveNumber(f, v),
              onChanged: (v) => _saveNumber(f, v),
            ),
          ),
        ],
      ),
    );
    Widget choiceRow({
      required String text,
      required List<String> options,
      required String value,
      required String Function(String) shown,
      required void Function(String) onPick,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: label.copyWith(color: p.textPrimary)),
          ),
          GestureDetector(
            onTap: () {
              final i = options.indexOf(value);
              onPick(options[(i + 1) % options.length]);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: p.border),
                color: p.surfaceAlt,
              ),
              child: Text(
                shown(value),
                style: label.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
    final brickNames = BrickType.all.map((b) => b.name).toList();
    final mortarLabels = MortarMix.all.map((m) => m.label).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            'The four material cards are computed from these. They start on the values your workbook holds, so nothing has to be entered before they print; change one and this project keeps your number.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 11.5,
            height: 1.45,
            color: p.textSecondary,
          ),
        ),
        caption(t('WALLS AND FLOORS', 'الحوائط والأرضيات')),
        for (final f in _walls) numberRow(f),
        caption(t('BRICKS', 'الطوب')),
        choiceRow(
          text: t('External wall brick', 'طوب الحوائط الخارجية'),
          options: brickNames,
          value: _v.externalBrick.name,
          shown: (n) =>
              _brickName(BrickType.fromName(n) ?? _v.externalBrick, ar),
          onPick: (n) {
            final b = BrickType.fromName(n);
            if (b != null) _saveBrick(external: true, b: b);
          },
        ),
        choiceRow(
          text: t('Internal wall brick', 'طوب الحوائط الداخلية'),
          options: brickNames,
          value: _v.internalBrick.name,
          shown: (n) =>
              _brickName(BrickType.fromName(n) ?? _v.internalBrick, ar),
          onPick: (n) {
            final b = BrickType.fromName(n);
            if (b != null) _saveBrick(external: false, b: b);
          },
        ),
        for (final f in _bricks) numberRow(f),
        caption(t('MORTAR', 'المونة')),
        choiceRow(
          text: t('Masonry mortar', 'مونة المباني'),
          options: mortarLabels,
          value: _v.masonryMortar.label,
          shown: (l) => l,
          onPick: (l) {
            final m = MortarMix.fromLabel(l);
            if (m != null) _saveMortar(masonry: true, m: m);
          },
        ),
        choiceRow(
          text: t('Plaster mortar', 'مونة المحارة'),
          options: mortarLabels,
          value: _v.plasterMortar.label,
          shown: (l) => l,
          onPick: (l) {
            final m = MortarMix.fromLabel(l);
            if (m != null) _saveMortar(masonry: false, m: m);
          },
        ),
        caption(t('CONCRETE MIX', 'خلطة الخرسانة')),
        for (final f in _mixFields) numberRow(f),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                _v.isSheetValues
                    ? t(
                        'These are the values your workbook holds.',
                        'دي قيم ملف الإكسل بتاعك.',
                      )
                    : t(
                        'Changed in this project. The sheet\'s values are still one tap away.',
                        'متغيرة في المشروع ده. قيم الشيت لسه على بعد ضغطة.',
                      ),
                style: label.copyWith(fontSize: 11, color: p.textSecondary),
              ),
            ),
            GestureDetector(
              key: const ValueKey('settings-materials-restore'),
              onTap: _restore,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.border),
                  color: p.surfaceAlt,
                ),
                child: Text(
                  t('Restore sheet values', 'رجع قيم الشيت'),
                  style: label.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
