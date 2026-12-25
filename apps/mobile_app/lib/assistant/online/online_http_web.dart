// No request from the browser build.
//
// The browser build exists to look at a screen. It has no key and no business
// calling a provider, so the call fails the way a missing network does and the
// offline assistant answers - which is the same path the phone takes when it is
// in airplane mode.
class HttpAnswer {
  const HttpAnswer(this.status, this.body);
  final int status;
  final String body;
}

Future<HttpAnswer> postJson({
  required String url,
  required Map<String, String> headers,
  required String body,
  required Duration timeout,
}) async => const HttpAnswer(0, '');
