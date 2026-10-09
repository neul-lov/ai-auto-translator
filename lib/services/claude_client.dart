import 'dart:convert';

import 'package:http/http.dart' as http;

class ClaudeException implements Exception {
  ClaudeException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ClaudeReply {
  ClaudeReply({required this.text, required this.content, required this.inputTokens, required this.outputTokens});

  /// Plain English text of the reply.
  final String text;

  /// Raw assistant content blocks, sent back unchanged on the next turn.
  final List<dynamic> content;
  final int inputTokens;
  final int outputTokens;
}

/// Minimal Claude Messages API client (there is no official Dart SDK, so this
/// talks to the REST endpoint directly). The conversation it keeps is English
/// only, which is the whole point of the app.
class ClaudeClient {
  ClaudeClient({required this.apiKey, required this.model, required this.effort, http.Client? client})
      : _client = client ?? http.Client();

  final String apiKey;
  final String model;
  final String effort;
  final http.Client _client;

  static const _system =
      'The user writes in Korean; their messages reach you machine-translated into English, '
      'and your reply will be machine-translated back into Korean. Reply in clear, plain English '
      'that translates well. Keep code, commands and identifiers in code blocks.';

  // Server-side refusal fallback is offered for Opus and Sonnet, not Haiku.
  bool get _useFallbacks => !model.contains('haiku');

  Future<ClaudeReply> send(List<Map<String, dynamic>> messages) async {
    final res = await _client.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'content-type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
        if (_useFallbacks) 'anthropic-beta': 'server-side-fallback-2026-07-01',
      },
      body: jsonEncode({
        'model': model,
        'max_tokens': 16000,
        'system': _system,
        'output_config': {'effort': effort},
        if (_useFallbacks) 'fallbacks': 'default',
        'messages': messages,
      }),
    );

    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode != 200) {
      String detail = body;
      try {
        detail = (jsonDecode(body) as Map<String, dynamic>)['error']['message'] as String;
      } catch (_) {}
      throw ClaudeException(switch (res.statusCode) {
        401 => 'Claude API 키가 올바르지 않아요.',
        429 => '요청이 너무 많아요. 잠시 후 다시 시도해 주세요.',
        _ => 'Claude 오류 ${res.statusCode}: $detail',
      });
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    if (data['stop_reason'] == 'refusal') {
      throw ClaudeException('Claude가 이 요청에는 답하지 않았어요.');
    }
    final content = data['content'] as List<dynamic>;
    final text = content
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] as String)
        .join('\n\n');
    final usage = data['usage'] as Map<String, dynamic>;
    return ClaudeReply(
      text: text,
      content: content,
      inputTokens: usage['input_tokens'] as int? ?? 0,
      outputTokens: usage['output_tokens'] as int? ?? 0,
    );
  }
}
