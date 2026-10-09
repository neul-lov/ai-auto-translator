import 'dart:convert';

import 'package:ai_auto_translator/services/claude_client.dart';
import 'package:ai_auto_translator/translators/translator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Marks text as translated so tests can see what was sent through.
class FakeTranslator implements Translator {
  final calls = <String>[];
  @override
  Future<String> translate(String text, {required Lang from, required Lang to}) async {
    calls.add(text);
    return '<${to.name}>$text';
  }
}

void main() {
  test('code blocks and inline code are not translated', () async {
    final t = FakeTranslator();
    const input = 'Run `ls -la` first.\n\n```bash\necho hi\n```\n\nThen done.';
    final out = await translatePreservingCode(t, input, from: Lang.en, to: Lang.ko);
    expect(out, '<ko>Run `ls -la` first.\n\n```bash\necho hi\n```\n\n<ko>Then done.');
    expect(t.calls, ['Run [[C0]] first.', 'Then done.']);
  });

  test('Claude client sends English history and reads text blocks', () async {
    late Map<String, dynamic> sent;
    late Map<String, String> headers;
    final mock = MockClient((req) async {
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      headers = req.headers;
      return http.Response(
        jsonEncode({
          'content': [
            {'type': 'thinking', 'thinking': '', 'signature': 'x'},
            {'type': 'text', 'text': 'Hello!'},
          ],
          'stop_reason': 'end_turn',
          'usage': {'input_tokens': 12, 'output_tokens': 3},
        }),
        200,
      );
    });
    final c = ClaudeClient(apiKey: 'k', model: 'claude-opus-5-5', effort: 'medium', client: mock);
    final r = await c.send([
      {'role': 'user', 'content': 'Hi'},
    ]);
    expect(r.text, 'Hello!');
    expect(r.content.length, 2);
    expect(r.inputTokens, 12);
    expect(sent['model'], 'claude-opus-5-5');
    expect(sent['fallbacks'], 'default');
    expect(sent['output_config'], {'effort': 'medium'});
    expect(headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
  });

  test('Haiku requests skip the fallback option', () async {
    late Map<String, dynamic> sent;
    final mock = MockClient((req) async {
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
          jsonEncode({'content': [], 'stop_reason': 'end_turn', 'usage': {}}), 200);
    });
    await ClaudeClient(apiKey: 'k', model: 'claude-haiku-5-5', effort: 'low', client: mock)
        .send([{'role': 'user', 'content': 'Hi'}]);
    expect(sent.containsKey('fallbacks'), isFalse);
  });
}
