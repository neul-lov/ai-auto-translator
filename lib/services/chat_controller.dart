import 'package:flutter/foundation.dart';

import '../models/settings.dart';
import '../translators/translator.dart';
import 'claude_client.dart';

class ChatMessage {
  ChatMessage({required this.fromUser, required this.korean, this.english, this.error = false});

  final bool fromUser;
  final String korean;
  final String? english;
  final bool error;
}

/// Runs one turn: Korean → English → Claude → English → Korean.
class ChatController extends ChangeNotifier {
  ChatController(this.settings);

  AppSettings settings;
  final messages = <ChatMessage>[];
  String? status;
  int totalInputTokens = 0;
  int totalOutputTokens = 0;

  // English-only history sent to Claude.
  final _history = <Map<String, dynamic>>[];

  bool get busy => status != null;

  void clear() {
    messages.clear();
    _history.clear();
    totalInputTokens = 0;
    totalOutputTokens = 0;
    notifyListeners();
  }

  Future<void> send(String korean) async {
    final input = korean.trim();
    if (input.isEmpty || busy) return;
    final translator = Translator.fromSettings(settings);
    final claude = ClaudeClient(
      apiKey: settings.claudeApiKey,
      model: settings.claudeModel,
      effort: settings.effort,
    );

    final pending = ChatMessage(fromUser: true, korean: input);
    messages.add(pending);
    _setStatus('영어로 번역 중…');

    try {
      final english = await translatePreservingCode(translator, input, from: Lang.ko, to: Lang.en);
      messages[messages.indexOf(pending)] = ChatMessage(fromUser: true, korean: input, english: english);
      _history.add({'role': 'user', 'content': english});

      _setStatus('Claude가 답변 중…');
      final reply = await claude.send(_history);
      _history.add({'role': 'assistant', 'content': reply.content});
      totalInputTokens += reply.inputTokens;
      totalOutputTokens += reply.outputTokens;

      _setStatus('한국어로 번역 중…');
      try {
        final koreanReply = await translatePreservingCode(translator, reply.text, from: Lang.en, to: Lang.ko);
        messages.add(ChatMessage(fromUser: false, korean: koreanReply, english: reply.text));
      } catch (e) {
        // Claude 답은 이미 받았고 대화 기록에도 들어갔다. 번역만 실패했으니 영어 답을 그대로 보여 준다.
        messages.add(ChatMessage(fromUser: false, korean: '(한국어 번역 실패: $e)\n\n${reply.text}', english: reply.text, error: true));
      }
    } catch (e) {
      // Drop a dangling user turn so the next request still alternates roles.
      if (_history.isNotEmpty && _history.last['role'] == 'user') _history.removeLast();
      messages.add(ChatMessage(fromUser: false, korean: e.toString(), error: true));
    } finally {
      _setStatus(null);
    }
  }

  void _setStatus(String? s) {
    status = s;
    notifyListeners();
  }
}
