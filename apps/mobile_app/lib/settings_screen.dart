import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'boq_rates.dart';
import 'number_input.dart';
import 'design/home_premium.dart';
import 'reports_screen.dart';
import 'ownership.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';
import 'app_route.dart';

// Settings. Nothing here is needed to design: the workbook is a comparison,
// not a dependency, and it is offered here rather than on the home screen so
// the app never reads as a reader of his file.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final rates = BoqRates.of(AppState.instance.project);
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
          Text(
            t('BILL OF QUANTITIES', 'حساب الكميات'),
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
            t(
              'Every line of the bill prints two figures: the net quantity the designs give, '
                  'and the same quantity with the waste allowance, because the bill is bought '
                  'from. Both allowances start on his sheet\'s own numbers and are kept in this '
                  'project.',
              'كل سطر في الجدول بيطبع رقمين: الصافي اللي التصميم بيديه، والصافي مع نسبة الهالك، '
                  'لأن الجدول بيتشترى بيه. النسبتين بيبدأوا من أرقام الشيت نفسه وبيتحفظوا في المشروع.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.45,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          _PercentRow(
            label: t('Steel, lap and waste', 'هالك ووصلات الحديد'),
            hint: t(
              'his sheet: ${BoqRates.sheetSteelWastePct.toStringAsFixed(0)} % (Tables C81)',
              'الشيت: ${BoqRates.sheetSteelWastePct.toStringAsFixed(0)}٪ (جداول C81)',
            ),
            value: rates.steelWastePct,
            fallback: BoqRates.sheetSteelWastePct,
            onChanged: (v) {
              AppState.instance.touch(BoqRates.module, BoqRates.steelKey, v);
              AppState.instance.flush();
            },
          ),
          const SizedBox(height: 10),
          _PercentRow(
            label: t('Concrete waste', 'هالك الخرسانة'),
            hint: t(
              'his sheet: ${BoqRates.sheetConcreteWastePct.toStringAsFixed(0)} % (Tables C82)',
              'الشيت: ${BoqRates.sheetConcreteWastePct.toStringAsFixed(0)}٪ (جداول C82)',
            ),
            value: rates.concreteWastePct,
            fallback: BoqRates.sheetConcreteWastePct,
            onChanged: (v) {
              AppState.instance.touch(BoqRates.module, BoqRates.concreteKey, v);
              AppState.instance.flush();
            },
          ),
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

/// One allowance, as a percentage he can type over. It is a number the bill is
/// bought from, so it is a field and not a fixed label; and it is written
/// through AppState, so the project keeps it and the bill reads it back.
class _PercentRow extends StatefulWidget {
  const _PercentRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.fallback,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final double value;

  /// The sheet's own figure, written back when the field is emptied: an empty
  /// field means "the sheet's number", not "zero waste".
  final double fallback;
  final ValueChanged<double> onChanged;

  @override
  State<_PercentRow> createState() => _PercentRowState();
}

class _PercentRowState extends State<_PercentRow> {
  late final TextEditingController _controller = TextEditingController(
    text: _text(widget.value),
  );

  static String _text(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _write(String raw) {
    final text = normalizeNumberText(raw).trim();
    if (text.isEmpty) {
      widget.onChanged(widget.fallback);
      return;
    }
    final v = parseNumber(text);
    // Half a typed number is not an error yet, and a 500 % waste is a slipped
    // digit rather than a rate: neither is written.
    if (v == null || v < 0 || v > 50) return;
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 12.5,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.hint,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10.5,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 78,
          child: TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              suffixText: '%',
              suffixStyle: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 12,
                color: p.textSecondary,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              filled: true,
              fillColor: p.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: BorderSide(color: p.border),
              ),
            ),
            onChanged: _write,
          ),
        ),
      ],
    );
  }
}
