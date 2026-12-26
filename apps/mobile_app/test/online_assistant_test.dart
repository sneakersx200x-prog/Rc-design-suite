import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/assistant/online/online_client.dart';
import 'package:astruct/assistant/online/online_config.dart';
import 'package:astruct/assistant/online/online_store.dart';

// The online assistant is the optional door, and what it must never do is the
// part worth testing: send a question with no key, call a provider it was not
// given, or print a citation the app's guides never carried.
class _MemoryFiles implements OnlineFiles {
  final Map<String, String> files = {};

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String data) async => files[name] = data;

  @override
  Future<void> remove(String name) async => files.remove(name);
}

void main() {
  test('no key, no door, and the reason is named', () {
    const none = OnlineConfig();
    expect(none.ready, isFalse);
    expect(none.missing, 'no key');
    const half = OnlineConfig(baseUrl: 'https://example.test/v1', key: 'k');
    expect(half.ready, isFalse);
    expect(half.missing, 'no model');
    const full = OnlineConfig(
      baseUrl: 'https://example.test/v1',
      model: 'm',
      key: 'k',
    );
    expect(full.ready, isTrue);
    expect(full.missing, isNull);
  });

  test('the endpoint is the base URL as a provider prints it', () {
    const a = OnlineConfig(baseUrl: 'https://example.test/v1', model: 'm');
    expect(a.endpoint, 'https://example.test/v1/chat/completions');
    const b = OnlineConfig(baseUrl: 'https://example.test/v1/', model: 'm');
    expect(b.endpoint, 'https://example.test/v1/chat/completions');
    const c = OnlineConfig(
      baseUrl: 'https://example.test/v1/chat/completions',
      model: 'm',
    );
    expect(c.endpoint, 'https://example.test/v1/chat/completions');
  });

  test('the key is not in the configuration that is written down', () {
    const config = OnlineConfig(
      baseUrl: 'https://example.test/v1',
      model: 'm',
      key: 'sk-secret',
    );
    expect(config.toJson().containsKey('key'), isFalse);
    expect('${config.toJson()}', isNot(contains('sk-secret')));
    // It is written only where the key file is written, and asked for.
    expect(config.toJson(withKey: true)['key'], 'sk-secret');
  });

  test('the settings survive a round trip, key included', () async {
    final files = _MemoryFiles();
    final store = OnlineStore(files: files);
    await store.save(
      const OnlineConfig(
        baseUrl: 'https://example.test/v1',
        model: 'm',
        key: 'sk-secret',
      ),
    );
    final back = await store.load();
    expect(back.baseUrl, 'https://example.test/v1');
    expect(back.model, 'm');
    expect(back.key, 'sk-secret');
    await store.clearKey();
    expect((await store.load()).hasKey, isFalse);
    // The address and the model stay: only the secret was removed.
    expect((await store.load()).model, 'm');
  });

  test('the preview says what would leave the phone', () {
    const payload = OnlinePayload(
      question: 'ليه البلاطة فشلت في القص؟',
      grounding: ['SLAB-08 بند 4-2-2-1-4-أ ص 4-21'],
    );
    final preview = payload.preview;
    expect(preview, contains('ليه البلاطة فشلت في القص؟'));
    expect(preview, contains('4-2-2-1-4-أ'));
    expect(preview, isNot(contains('key')));
  });

  test('with nothing found, the model is told there is nothing', () {
    const payload = OnlinePayload(question: 'q', grounding: []);
    expect(payload.preview, contains('not sure'));
    final request = payload.toRequest('m');
    expect(request['model'], 'm');
    final messages = request['messages']! as List;
    expect((messages.first as Map)['content'], kOnlineSystemPrompt);
    // The prompt itself carries the rule that matters.
    expect(kOnlineSystemPrompt, contains('Never invent a clause'));
  });

  test('a citation the guides do not carry is marked, not shown as ours', () {
    final bad = unverifiedCitations(
      'راجع البند 6-2-1-1 ص 6-3 والبند 4-9-9-9 ص 4-10',
      ['SLAB-01 بند 6-2-1-1 ص 6-3'],
    );
    expect(bad, ['4-9-9-9']);
    final good = unverifiedCitations('البند 6-2-1-1 ص 6-3', [
      'SLAB-01 بند 6-2-1-1 ص 6-3',
    ]);
    expect(good, isEmpty);
  });

  test('a reply is read, and a body that is not one is refused', () {
    expect(replyText('{"choices":[{"message":{"content":"  نص  "}}]}'), 'نص');
    expect(replyText('{"choices":[]}'), isNull);
    expect(replyText('not json'), isNull);
    expect(replyText('{"error":{"message":"bad key"}}'), isNull);
  });

  test('a question with no key never leaves the phone', () async {
    await expectLater(
      askOnline(
        config: const OnlineConfig(),
        payload: const OnlinePayload(question: 'q', grounding: []),
      ),
      throwsA(isA<OnlineFailure>()),
    );
  });
}
