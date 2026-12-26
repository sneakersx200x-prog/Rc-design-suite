// One HTTP POST, on the phone.
//
// Written on dart:io rather than a package: the app already ships without an
// HTTP client, and adding one for a single request is a dependency to keep
// current for no gain. The connection is closed on every path.
import 'dart:convert';
import 'dart:io';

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
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.postUrl(Uri.parse(url)).timeout(timeout);
    headers.forEach(request.headers.set);
    request.add(utf8.encode(body));
    final response = await request.close().timeout(timeout);
    final text = await response.transform(utf8.decoder).join().timeout(timeout);
    return HttpAnswer(response.statusCode, text);
  } finally {
    client.close(force: true);
  }
}
