// Asking the model, and reading what comes back.
//
// Everything here can fail, and every failure has a name the screen can act on:
// no key, no network, an HTTP error, a body that is not what was expected. The
// screen turns any of them into the same sentence - the offline assistant still
// answers, and the question is not lost.
import 'dart:convert';

import 'online_config.dart';
import 'online_http_io.dart'
    if (dart.library.html) 'online_http_web.dart'
    as http;

/// Why a question did not reach the model. The message is for a person: it says
/// what failed, not which exception class was thrown.
class OnlineFailure implements Exception {
  OnlineFailure(this.reason);
  final String reason;

  @override
  String toString() => reason;
}

/// Sends the payload and returns the reply, with the citations the app could
/// not verify separated out.
Future<OnlineReply> askOnline({
  required OnlineConfig config,
  required OnlinePayload payload,
  Duration timeout = const Duration(seconds: 40),
}) async {
  if (!config.ready) {
    throw OnlineFailure('the assistant has no key or no address yet');
  }
  final body = jsonEncode(payload.toRequest(config.model));
  final answer = await http.postJson(
    url: config.endpoint,
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${config.key}',
    },
    body: body,
    timeout: timeout,
  );
  if (answer.status < 200 || answer.status >= 300) {
    // The status only. The body can echo the request, and the request carries
    // the key in its header - it is not quoted anywhere a person can read.
    throw OnlineFailure('the provider answered ${answer.status}');
  }
  final text = replyText(answer.body);
  if (text == null) {
    throw OnlineFailure('the answer was not in the shape this app reads');
  }
  return OnlineReply(
    text: text,
    unverified: unverifiedCitations(text, payload.grounding),
  );
}

/// The message text of an OpenAI-compatible reply, or null when the body is not
/// one. Null is not an error the reader sees: it becomes the same failure the
/// screen already handles.
String? replyText(String body) {
  try {
    final j = jsonDecode(body);
    if (j is! Map) return null;
    final choices = j['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    if (first is! Map) return null;
    final message = first['message'];
    if (message is! Map) return null;
    final content = message['content'];
    if (content is! String || content.trim().isEmpty) return null;
    return content.trim();
  } catch (_) {
    return null;
  }
}
