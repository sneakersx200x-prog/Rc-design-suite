// The optional online assistant: what it is configured with, what it is asked,
// and what it is allowed to say.
//
// Three rules are the whole design, and they are the ones he set:
//
//   - **the offline assistant is the assistant.** This one is an extra door
//     that opens only when someone has put a key in Settings and has agreed to
//     pay for the questions. With no key the door is shut, with a reason.
//   - **nothing about his project leaves the phone without being shown first.**
//     The question and the grounding are assembled here, as a visible preview,
//     and sent only after he taps.
//   - **the model answers from the app's guides and may say "not sure".** The
//     prompt carries the guide steps the search found, and the instruction that
//     a clause not in them must not be produced. A reply that cites a clause is
//     checked against the guides before it is shown, and a citation that is not
//     there is labelled as the model's, not the app's.
//
// The provider is any OpenAI-compatible endpoint: base URL, model and key, all
// three empty until someone fills them. No provider is baked in.

/// Where the questions go. Empty until the reader fills it.
class OnlineConfig {
  const OnlineConfig({this.baseUrl = '', this.model = '', this.key = ''});

  final String baseUrl, model, key;

  bool get hasKey => key.trim().isNotEmpty;
  bool get hasBaseUrl => baseUrl.trim().isNotEmpty;
  bool get hasModel => model.trim().isNotEmpty;

  /// True when a question could be sent at all.
  bool get ready => hasKey && hasBaseUrl && hasModel;

  /// Why the door is shut, in the reader's words. Null when it is open.
  String? get missing => !hasKey
      ? 'no key'
      : !hasBaseUrl
      ? 'no base URL'
      : !hasModel
      ? 'no model'
      : null;

  /// The endpoint a chat request goes to. The base URL is what a provider
  /// prints, with or without its path, so both forms are accepted.
  String get endpoint {
    final b = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (b.endsWith('/chat/completions')) return b;
    return '$b/chat/completions';
  }

  OnlineConfig copyWith({String? baseUrl, String? model, String? key}) =>
      OnlineConfig(
        baseUrl: baseUrl ?? this.baseUrl,
        model: model ?? this.model,
        key: key ?? this.key,
      );

  /// The configuration without the key: what may be written to a file, logged,
  /// or put in a report.
  Map<String, Object?> toJson({bool withKey = false}) => {
    'baseUrl': baseUrl,
    'model': model,
    if (withKey) 'key': key,
  };

  static OnlineConfig fromJson(Map<String, Object?> j) => OnlineConfig(
    baseUrl: '${j['baseUrl'] ?? ''}',
    model: '${j['model'] ?? ''}',
    key: '${j['key'] ?? ''}',
  );
}

/// What would be sent, as the reader sees it before he sends it.
class OnlinePayload {
  const OnlinePayload({required this.question, required this.grounding});

  final String question;

  /// The guide steps the offline search found, as lines of the app's own text.
  final List<String> grounding;

  String get preview => [
    'Q: $question',
    if (grounding.isEmpty)
      '(no guide step matched; the model will be told to say it is not sure)'
    else
      for (final g in grounding) '• $g',
  ].join('\n');

  Map<String, Object?> toRequest(String model) => {
    'model': model,
    'temperature': 0,
    'messages': [
      {'role': 'system', 'content': kOnlineSystemPrompt},
      {
        'role': 'user',
        'content': [
          'QUESTION: $question',
          if (grounding.isNotEmpty) ...['', 'GUIDE STEPS:', ...grounding],
        ].join('\n'),
      },
    ],
  };
}

/// The instruction that keeps the model inside the app's own material.
///
/// It is long on purpose: every line is one of the failures the assistant must
/// not have - an invented clause, a guessed number, a confident answer to a
/// question the guides do not cover.
const String kOnlineSystemPrompt =
    'You are the engineering assistant inside ASTRUCT, an Egyptian reinforced '
    'concrete design app that follows ECP 203-2025.\n'
    'Answer ONLY from the GUIDE STEPS given with the question. They are the '
    'app\'s own guide text, and each carries the clause and page it was read '
    'from.\n'
    'Rules, in order:\n'
    '1. Never invent a clause, a table, an equation, a page or a number. If the '
    'guide steps do not contain it, say "مش متأكد" and say which element\'s '
    'guide to open.\n'
    '2. Every engineering claim you make must name the clause and page it came '
    'from, exactly as the guide steps print them.\n'
    '3. If the question is not about the design of a reinforced concrete member, '
    'say that it is outside what you answer.\n'
    '4. Symbols stay as the guide prints them (q_u, f_cu, b·d). Do not rename '
    'them.\n'
    '5. Answer in the language of the question, in short sentences.';

/// One reply, and what the app could verify about it.
class OnlineReply {
  const OnlineReply({required this.text, required this.unverified});

  final String text;

  /// Clause references the reply printed that the guides do not carry. Shown to
  /// the reader as the model's, not the app's: the app's own citations are the
  /// guide's, and it does not vouch for these.
  final List<String> unverified;

  bool get clean => unverified.isEmpty;
}

/// Finds the clause references in a reply that are not in the grounding, so a
/// citation the model made up is never shown as if the app had read it.
List<String> unverifiedCitations(String reply, List<String> grounding) {
  final known = grounding.join(' ');
  final out = <String>[];
  for (final m in RegExp(r'\d+(?:-\d+){2,}').allMatches(reply)) {
    final ref = m.group(0)!;
    if (known.contains(ref)) continue;
    if (!out.contains(ref)) out.add(ref);
  }
  return out;
}
