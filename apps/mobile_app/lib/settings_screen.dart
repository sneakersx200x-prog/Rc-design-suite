import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/home_premium.dart';
import 'reports_screen.dart';
import 'ownership.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';
import 'app_route.dart';
import 'update/install_apk.dart';

// Settings. Nothing here is needed to design: the workbook is a comparison,
// not a dependency, and it is offered here rather than on the home screen so
// the app never reads as a reader of his file.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: Text(
          t('Settings', 'الإعدادات'),
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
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
              AppState.instance.setLanguage(v);
              AppState.instance.flush();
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
              AppState.instance.setThemeMode(v);
              AppState.instance.flush();
            },
          ),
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
          const WorkbookCard(),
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
          const OwnershipNotice(compact: true, onDark: false),
        ],
      ),
    );
  }
}

/// A line that appears only when notifications are switched off for this app.
class _NotificationNotice extends StatelessWidget {
  const _NotificationNotice({required this.t});

  final String Function(String, String) t;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return FutureBuilder<bool>(
      future: notificationsEnabled(),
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
