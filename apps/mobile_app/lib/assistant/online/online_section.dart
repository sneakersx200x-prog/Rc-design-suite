// The online assistant's three fields, in Settings, with the sentence that has
// to be read before a key is typed.
//
// What this screen refuses to do: hide that each question is paid for, hide
// where the key is kept, or leave a key behind after it was removed. What it
// does not claim: that the key is in a hardware keystore. It is in the app's
// private folder, and the line under the field says so - a promise the app
// cannot keep is worse than the limit it can state.
import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';

import '../../app_state.dart';
import '../assistant_screen.dart';
import 'online_config.dart';
import 'online_store.dart';

class OnlineAssistantSection extends StatefulWidget {
  const OnlineAssistantSection({super.key, this.store});

  final OnlineStore? store;

  @override
  State<OnlineAssistantSection> createState() => _OnlineAssistantSectionState();
}

class _OnlineAssistantSectionState extends State<OnlineAssistantSection> {
  late final OnlineStore _store = widget.store ?? OnlineStore();
  final TextEditingController _base = TextEditingController();
  final TextEditingController _model = TextEditingController();
  final TextEditingController _key = TextEditingController();
  bool _loaded = false;
  bool _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // After the first frame: the section opens with empty fields and fills
    // them, rather than holding the sheet back on a file read.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _base.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final c = await _store.load().timeout(AppState.storeTimeout);
      if (!mounted) return;
      setState(() {
        _base.text = c.baseUrl;
        _model.text = c.model;
        _key.text = c.key;
        _loaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  Future<void> _save() async {
    final config = OnlineConfig(
      baseUrl: _base.text.trim(),
      model: _model.text.trim(),
      key: _key.text.trim(),
    );
    try {
      await _store.save(config).timeout(AppState.storeTimeout);
      if (!mounted) return;
      setState(() => _saved = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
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
          fontFamilyFallback: arabic,
          fontSize: size,
          height: lineHeight(1.45),
          color: colour,
          fontWeight: weight,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('THE ONLINE ASSISTANT (OPTIONAL)', 'المساعد الأونلاين (اختياري)'),
          style: style(10, muted, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          t(
            'The assistant answers from the app\'s guides without any of this. '
                'These three fields add a model that can discuss the answer in '
                'free words. Every question is paid for by whoever owns the key, '
                'and nothing about your project is sent until you have seen '
                'what would be sent and agreed to it.',
            'المساعد بيجاوب من جايدات التطبيق من غير الحاجات دي. التلات خانات دول '
                'بيضيفوا موديل يقدر يتناقش في الإجابة بكلام حر. كل سؤال بيتحسب '
                'على صاحب المفتاح، ومفيش أي حاجة عن مشروعك بتتبعت قبل ما تشوف '
                'اللي هيتبعت وتوافق.',
          ),
          style: style(11, muted),
        ),
        const SizedBox(height: 10),
        _field(
          controller: _base,
          label: t('Base URL', 'رابط الأساس'),
          hint: 'https://api.example.com/v1',
          style: style,
        ),
        const SizedBox(height: 8),
        _field(
          controller: _model,
          label: t('Model', 'الموديل'),
          hint: 'model-name',
          style: style,
        ),
        const SizedBox(height: 8),
        _field(
          controller: _key,
          label: t('Key', 'المفتاح'),
          hint: '••••••••',
          obscure: true,
          style: style,
        ),
        const SizedBox(height: 6),
        Text(
          t(
            'The key is kept in this app\'s own private folder on the phone, in '
                'its own file, and it never appears in a log, a report or an '
                'export. It is not in a hardware keystore yet.',
            'المفتاح بيتحفظ في مجلد التطبيق الخاص على الموبايل، في ملف لوحده، '
                'وعمره ما بيظهر في لوج ولا بلاغ ولا تصدير. لسه مش في مخزن '
                'مفاتيح العتاد.',
          ),
          style: style(9.5, muted),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton(
              onPressed: _loaded ? _save : null,
              child: Text(t('Save', 'احفظ')),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: _loaded
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AssistantScreen(),
                      ),
                    )
                  : null,
              child: Text(t('Open the assistant', 'افتح المساعد')),
            ),
          ],
        ),
        if (_saved)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              t('Saved on this phone.', 'اتحفظ على الموبايل.'),
              style: style(10, scheme.primary),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              t('It was not saved: $_error', 'ماتحفظش: $_error'),
              style: style(10, scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required TextStyle Function(double, Color, {FontWeight? weight}) style,
    bool obscure = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: style(12, scheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
