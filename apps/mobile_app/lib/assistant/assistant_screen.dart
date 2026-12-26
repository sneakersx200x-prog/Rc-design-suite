// The assistant as a page: ask a question, get the guide's own answer.
//
// The rules this screen is built on, in the order they matter:
//
//   - it answers from the guides and nothing else, so every card shows the
//     clause and the page it came from, and a card with no clause says so;
//   - when the search finds nothing it says "مش متأكد" and names where to look,
//     because a confident answer built on one shared word is how a clause
//     number gets invented;
//   - it does no work in build. The search is a keystroke-triggered isolate
//     call whose result is stored; a language or theme switch rebuilds this
//     screen and touches no file and no index, which is the freeze he reported
//     when a switch rebuilt a screen that read its data in build.
import 'dart:async';
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../design/sheet_dialog.dart';
import '../design/sheet_scaffold.dart';
import '../guide_numbers.dart' show GuideNumber;
import '../guide_steps.dart' show guideText, plain;
import 'assistant_kb.dart';
import 'assistant_search.dart';
import 'citation_standing.dart';
import 'online/online_client.dart';
import 'online/online_config.dart';
import 'online/online_store.dart';
import 'symbol_legend.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    super.key,
    this.initialQuestion,
    this.onlineStore,
    this.screenTitle,
  });

  /// The title of the screen this page was opened from, when it was opened from
  /// one. It names the element the question is about and tilts the search
  /// toward that element's guide; null when it was opened from the menu.
  final String? screenTitle;

  /// A test's own online settings; the app reads the phone's folder.
  final OnlineStore? onlineStore;

  /// A question to run on open, so "إيه ده؟" beside a field lands on the answer
  /// instead of on an empty search box.
  final String? initialQuestion;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _text = TextEditingController();
  Timer? _debounce;

  /// The last answer. Null before the first search: the screen then shows what
  /// it can be asked, not a spinner.
  KbAnswer? _answer;
  bool _busy = false;

  /// Answers can arrive out of order when the reader types fast. Only the
  /// newest question is allowed to draw.
  int _asked = 0;

  /// The optional door. Null until the settings file has been read; not ready
  /// when no key, no address or no model has been set, and then the line under
  /// the answer says which one is missing instead of a button that does
  /// nothing.
  late final OnlineStore _online = widget.onlineStore ?? OnlineStore();
  OnlineConfig? _config;
  bool _consent = false;
  bool _onlineBusy = false;
  OnlineReply? _onlineReply;
  String? _onlineError;

  @override
  void initState() {
    super.initState();
    // The online settings, after the first frame: this screen opens on the
    // offline answer, and a file read here would hold its first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOnline());
    final q = widget.initialQuestion;
    if (q != null && q.trim().isNotEmpty) {
      _text.text = q;
      // After the first frame: the search runs off the main isolate, but
      // starting it inside initState still holds the route's first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _run(q));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      if (_answer != null) setState(() => _answer = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(value));
  }

  Future<void> _loadOnline() async {
    try {
      final config = await _online.load();
      final consent = await _online.hasConsent();
      if (!mounted) return;
      setState(() {
        _config = config;
        _consent = consent;
      });
    } catch (_) {
      // A settings file that cannot be read leaves the door shut, which is the
      // same state as no key: the offline assistant is unaffected.
      if (!mounted) return;
      setState(() => _config = const OnlineConfig());
    }
  }

  /// The question, the consent, the preview, then the model.
  ///
  /// Nothing is sent before the reader has seen the exact payload. A failure
  /// leaves the offline answer on the screen and says why: the question is not
  /// lost, and the app never says "failed" where it can answer from the guides.
  Future<void> _askOnline(String question) async {
    final config = _config;
    if (config == null || !config.ready) return;
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    final answer = _answer;
    final payload = OnlinePayload(
      question: question,
      // Three steps, not eight: the preview has to be readable on a phone, and
      // every step sent is paid for. The first three are the ones the search
      // ranked highest, which is the same order the screen shows.
      grounding: [
        for (final hit in (answer?.hits ?? const <KbHit>[]).take(3))
          // The same rule as the screen: a clause number only when it was
          // read. An unread one is described, not numbered, so the model
          // cannot hand back a number we never checked.
          '${hit.entry.moduleAr} ${hit.entry.n} — ${hit.entry.title}: '
              '${hit.entry.check}'
              '${hit.entry.firstClause == null ? '' : ' (${standingOf(hit.entry.firstClause!.ref) == CitationStanding.verified ? 'بند ${hit.entry.firstClause!.ref} ص ${hit.entry.firstClause!.page} — ${standingForPrompt(standingOf(hit.entry.firstClause!.ref))}' : 'بند غير مقروء — ${standingForPrompt(standingOf(hit.entry.firstClause!.ref))}'})'}',
      ],
    );

    if (!_consent) {
      final agreed = await showDialog<bool>(
        context: context,
        builder: (ctx) => SheetDialog(
          title: t('Paid questions', 'أسئلة مدفوعة'),
          body: t(
            'Every question is sent to the provider you configured, and it is '
                'counted against the key you entered. Nothing about your '
                'project is sent unless it is in the question or in the guide '
                'steps below, and you will see both before anything leaves the '
                'phone.\n\nAgree once and the app will not ask again.',
            'كل سؤال بيتبعت للمزوّد اللي ظبّطته، وبيتحسب على المفتاح اللي كتبته. '
                'مفيش أي حاجة عن مشروعك بتتبعت إلا لو هي في السؤال أو في خطوات '
                'الجايد اللي تحت، وهتشوف الاتنين قبل أي حاجة تطلع من الموبايل.\n\n'
                'لو وافقت مرة، التطبيق مش هيسأل تاني.',
          ),
          confirmLabel: t('AGREE', 'أوافق'),
          cancelLabel: t('NOT NOW', 'مش دلوقتي'),
          onConfirm: () => Navigator.of(ctx).pop(true),
        ),
      );
      if (agreed != true) return;
      await _online.setConsent(true);
      if (!mounted) return;
      setState(() => _consent = true);
    }

    final preview = payload.preview;
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => SheetDialog(
        title: t('This is what will be sent', 'ده اللي هيتبعت'),
        body: preview,
        confirmLabel: t('SEND', 'ابعت'),
        cancelLabel: t('CANCEL', 'إلغاء'),
        onConfirm: () => Navigator.of(ctx).pop(true),
      ),
    );
    if (send != true) return;

    setState(() {
      _onlineBusy = true;
      _onlineError = null;
      _onlineReply = null;
    });
    try {
      final reply = await askOnline(config: config, payload: payload);
      if (!mounted) return;
      setState(() {
        _onlineReply = reply;
        _onlineBusy = false;
      });
    } on OnlineFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _onlineError = e.reason;
        _onlineBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _onlineError = '$e';
        _onlineBusy = false;
      });
    }
  }

  /// The element the reader is standing on, if any.
  String? get _moduleHint => moduleForScreenTitle(widget.screenTitle);

  Future<void> _run(String question) async {
    final id = ++_asked;
    setState(() => _busy = true);
    final answer = await askGuides(question, moduleHint: _moduleHint);
    if (!mounted || id != _asked) return;
    setState(() {
      _answer = answer;
      _busy = false;
    });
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

    final answer = _answer;
    return SheetScaffold(
      title: t('Assistant', 'المساعد الهندسي'),
      // No "offline" in the interface: he reads the word as a limitation, and
      // the assistant answers from the guides whether or not there is a network.
      subtitle: t('ASSISTANT / THE GUIDES', 'المساعد / الجايدات'),
      // Nothing here is graded, so the bar carries no verdict.
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Text(
          t(
            'Ask in your own words. The answer comes from the element guides '
                'this app already carries, with the clause and page it was '
                'read from.',
            'اسأل بكلامك. الإجابة من جايدات العناصر اللي جوه التطبيق، ومعاها '
                'البند والصفحة اللي اتقرأ منها.',
          ),
          style: style(10, muted),
        ),
        if (_moduleHint != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.my_location, size: 12, color: scheme.primary),
              const SizedBox(width: 5),
              Expanded(
                child: guideText(
                  t(
                    'Answering about this screen: ${widget.screenTitle}',
                    'بجاوب على شاشة ${widget.screenTitle}',
                  ),
                  style(10, scheme.primary, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _text,
          onChanged: _typed,
          onSubmitted: _run,
          textInputAction: TextInputAction.search,
          style: style(13, scheme.onSurface),
          decoration: InputDecoration(
            hintText: t(
              'Why did the slab fail in shear?',
              'ليه البلاطة فشلت في القص؟',
            ),
            hintStyle: style(12, muted),
            prefixIcon: const Icon(Icons.search, size: 18),
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            TextButton(
              onPressed: _busy ? null : () => _run(_text.text),
              child: Text(t('Ask', 'اسأل')),
            ),
            if (_busy)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Text(
                  t('Searching the guides…', 'بيدوّر في الجايدات…'),
                  style: style(10, muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        // The optional door sits beside the question it acts on, not under a
        // screenful of results: a door the reader has to scroll to find is a
        // door that is not there.
        _onlineAction(t, style, muted, scheme),
        const SizedBox(height: 8),
        if (answer == null) _whatItKnows(t, style, muted, scheme),
        if (answer != null && !answer.found) ...[
          _notSure(answer, t, style, muted, scheme),
          const SizedBox(height: 12),
          // What it does know, under the sentence that says it does not know
          // this: the reader's next tap is there instead of being a dead end.
          _whatItKnows(t, style, muted, scheme),
        ],
        if (answer != null && answer.found) ...[
          if (answer.clauseQuery != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                t(
                  'Read as a clause reference: ${answer.clauseQuery}',
                  'اتقرأ كإشارة بند: ${answer.clauseQuery}',
                ),
                style: style(10, muted),
              ),
            ),
          for (final hit in answer.hits) _card(hit, t, style, muted, scheme),
        ],
        const SizedBox(height: 10),
        _onlineResult(t, style, muted, scheme),
      ],
    );
  }

  /// What the assistant can be asked before anything is typed: the elements it
  /// has guides for, and how many steps each carries.
  Widget _whatItKnows(
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    final counts = <String, int>{};
    for (final e in kAssistantKb) {
      counts[e.module] = (counts[e.module] ?? 0) + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('IT ANSWERS ABOUT', 'بيجاوب في'),
          style: style(9.5, muted, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in kAssistantModules.entries)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '${e.value} · ${counts[e.key] ?? 0}',
                  style: style(10, scheme.onSurface),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          t(
            'It never invents a clause. A step the guides do not carry comes '
                'back as "not sure", with the element named.',
            'عمره ما يخترع بند. أي خطوة مش في الجايد بترجع «مش متأكد» ومعاها '
                'اسم العنصر.',
          ),
          style: style(10, muted),
        ),
      ],
    );
  }

  Widget _notSure(
    KbAnswer answer,
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t('Not sure', 'مش متأكد'),
            style: style(12.5, scheme.onSurface, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            t(
              'No step in the guides matches this question, and a guess is not '
                  'an answer. Open the element\'s guide from its screen, or ask '
                  'with a word the step uses: shear, punching, cover, lap.',
              'مفيش خطوة في الجايدات تطابق السؤال، والتخمين مش إجابة. افتح جايد '
                  'العنصر من شاشته، أو اسأل بكلمة الخطوة نفسها: قص، اختراق، '
                  'غطاء، وصلة.',
            ),
            style: style(10.5, muted),
          ),
        ],
      ),
    );
  }

  /// The door itself: a button when the three fields are set, and a line that
  /// names what is missing when they are not. Never a disabled button with no
  /// reason.
  Widget _onlineAction(
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    final config = _config;
    if (config == null) return const SizedBox.shrink();
    if (!config.ready) {
      return Text(
        t(
          'The online model is not set up. Settings → the online assistant '
              'takes a base URL, a model and a key, and the answer above is '
              'from the guides whether or not it is set up.',
          'الموديل الأونلاين مش متظبط. الإعدادات ← المساعد الأونلاين بياخد رابط '
              'أساس وموديل ومفتاح، والإجابة اللي فوق من الجايدات سواء اتظبط أو لا.',
        ),
        style: style(9.5, muted),
      );
    }
    final question = _text.text.trim();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: _onlineBusy || question.isEmpty
            ? null
            : () => _askOnline(question),
        icon: const Icon(Icons.cloud_outlined, size: 16),
        label: Text(
          _onlineBusy
              ? t('Asking the model…', 'بيبعت للموديل…')
              : t('Ask the model too', 'اسأل الموديل كمان'),
        ),
      ),
    );
  }

  /// What came back: the model's answer, its unverified citations, or the
  /// reason it did not answer - with the guide answer above it untouched.
  Widget _onlineResult(
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    if (_onlineError == null && _onlineReply == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_onlineError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              t(
                'The model did not answer: $_onlineError. The answer above is '
                    'from the guides and stands.',
                'الموديل مجاوبش: $_onlineError. الإجابة اللي فوق من الجايدات '
                    'وزي ما هي.',
              ),
              style: style(10, scheme.error),
            ),
          ),
        if (_onlineReply != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: 0.10),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('FROM THE MODEL', 'من الموديل'),
                  style: style(9, muted, weight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                guideText(_onlineReply!.text, style(12, scheme.onSurface)),
                if (!_onlineReply!.clean)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: guideText(
                      t(
                        'These references are not in the app guides, so the app '
                            'does not vouch for them: '
                            '${_onlineReply!.unverified.join(', ')}',
                        'الأرقام دي مش موجودة في جايدات التطبيق، فالتطبيق مش '
                            'ضامنها: ${_onlineReply!.unverified.join(', ')}',
                      ),
                      style(10, scheme.error),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _card(
    KbHit hit,
    String Function(String, String) t,
    TextStyle Function(double, Color, {FontWeight? weight}) style,
    Color muted,
    ColorScheme scheme,
  ) {
    final e = hit.entry;
    final clause = e.firstClause;
    final ar = AppState.instance.language == 'ar';
    // The guide's own paragraph sometimes quotes the number the card withheld.
    // The card says so, rather than leaving the reader to find the number under
    // a line that says there is none.
    final quotesInNote =
        clause != null &&
        e.note != null &&
        e.note!.contains(clauseRefLabel(clause.ref));
    // The step's own numbers first - the guide labels those explicitly - then
    // the names the guide writes beside a symbol in its sentences. A symbol the
    // numbers already named is not named twice.
    final legend = <SymbolName>[
      for (final n in _labelled(e.numbers)) SymbolName(n.value, n.label),
      for (final l in legendOf(e))
        if (!_labelled(e.numbers).any((n) => n.value.trim() == l.symbol)) l,
    ];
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${e.moduleAr} · ${e.n}',
                  style: style(9, muted, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                // Every guide string goes through guideText: the guides mix
                // Arabic with Latin symbols (q_cu, b·d, Q), and a plain Text
                // reverses the Arabic around them - the one thing the rest of
                // the app already solved in one place.
                child: guideText(
                  plain(e.title),
                  style(13, scheme.onSurface, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          guideText(plain(e.check), style(12.5, scheme.onSurface)),
          // A clause number is printed only when the page it names has been
          // read. The register knows which ones were read and which are only
          // index entries, and a number on this screen is read as "we checked
          // this": an engineer who quotes an unread clause to a reviewer is the
          // defect this rule exists to prevent. The step is still shown; the
          // number is not.
          if (clause != null &&
              standingOf(clause.ref) == CitationStanding.verified) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: guideText(
                t(
                  'Clause ${clauseRefLabel(clause.ref)} · ${pageLabel(clause.page)}',
                  'البند ${clauseRefLabel(clause.ref)} · ${pageLabel(clause.page)}',
                ),
                style(10, scheme.primary, weight: FontWeight.w700),
              ),
            ),
            // Whether that clause was read on the page or is only an index
            // entry, said beside the citation and in the register's own words.
            // An answer that prints both with the same confidence teaches the
            // engineer to trust the wrong one.
            if (standingNote(standingOf(clause.ref), arabic: ar) != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: guideText(
                  standingNote(standingOf(clause.ref), arabic: ar)!,
                  style(
                    9.5,
                    standingOf(clause.ref) == CitationStanding.verified
                        ? scheme.primary
                        : scheme.error,
                  ),
                ),
              ),
          ] else if (clause != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  guideText(
                    withheldClauseLine(standingOf(clause.ref), arabic: ar),
                    style(10, scheme.error),
                  ),
                  if (quotesInNote)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: guideText(
                        guideQuotesNumberLine(arabic: ar),
                        style(9.5, scheme.error),
                      ),
                    ),
                  if (standingNote(standingOf(clause.ref), arabic: ar) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: guideText(
                        standingNote(standingOf(clause.ref), arabic: ar)!,
                        style(9.5, scheme.error),
                      ),
                    ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: guideText(
                t(
                  'No clause: the guide carries none for this step',
                  'مفيش بند: الجايد مابيحملش بند للخطوة دي',
                ),
                style(10, muted),
              ),
            ),
          if (e.cell != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: guideText(
                t('Sheet cell: ${e.cell}', 'خانة الشيت: ${e.cell}'),
                style(9.5, muted),
              ),
            ),
          // The note is the guide's own paragraph and it is not edited here.
          // It is set as its sentences, one under the other, because a wall of
          // 10 px Arabic is where a word like «مالهاش» gets read as two.
          if (e.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in _sentences(plain(e.note!)))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: guideText(line, style(12, muted)),
                    ),
                ],
              ),
            ),
          if (legend.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('THE SYMBOLS IN THIS STEP', 'الرموز في الخطوة دي'),
                    style: style(9, muted, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  for (final l in legend)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: guideText(
                        '${l.symbol} — ${l.name}',
                        style(11, scheme.onSurface),
                      ),
                    ),
                ],
              ),
            ),
          if (e.id.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(e.id, style: style(9, muted)),
            ),
        ],
      ),
    );
  }
}

/// The guide's note as its sentences. Nothing is reworded and nothing is
/// dropped: the same characters, broken where the writer broke them, because a
/// long line of small Arabic is where a word gets read as two.
List<String> _sentences(String text) => text
    .split(RegExp(r'\n+'))
    .expand((p) => p.split(RegExp(r'(?<=[.؟!])\s+')))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList(growable: false);

/// The numbers a step prints, each with the guide's label for it, one row per
/// symbol. A symbol the guides never labelled is left out rather than explained
/// by a guess: a wrong meaning beside a symbol is worse than no meaning.
List<GuideNumber> _labelled(List<GuideNumber> numbers) {
  final seen = <String>{};
  final out = <GuideNumber>[];
  for (final n in numbers) {
    if (n.label.trim().isEmpty) continue;
    if (n.value.trim().isEmpty) continue;
    if (!seen.add(n.value.trim())) continue;
    out.add(n);
  }
  return out;
}
