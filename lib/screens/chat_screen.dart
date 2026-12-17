import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/settings.dart';
import '../services/chat_controller.dart';
import 'settings_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController _chat = ChatController(widget.settings);
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _chat.addListener(_onChange);
    if (!_chat.settings.isReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openSettings());
    }
  }

  @override
  void dispose() {
    _chat.removeListener(_onChange);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChange() {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.of(context).push<AppSettings>(
      MaterialPageRoute(builder: (_) => SettingsScreen(settings: _chat.settings)),
    );
    if (updated != null) _chat.settings = updated;
  }

  void _send() {
    if (!_chat.settings.isReady) {
      _openSettings();
      return;
    }
    // 답을 기다리는 중에 Enter 를 누르면 보내지도 않고 입력만 지워지던 것을 막는다
    if (_chat.busy) return;
    final text = _input.text;
    _input.clear();
    _chat.send(text);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 자동 번역 채팅'),
        actions: [
          IconButton(
            tooltip: '새 대화',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _chat.busy ? null : _chat.clear,
          ),
          IconButton(
            tooltip: '설정',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _chat.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        '한국어로 입력하면 영어로 번역해서 Claude에게 보내고,\n답변은 다시 한국어로 보여드려요.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _chat.messages.length,
                    itemBuilder: (_, i) => _Bubble(message: _chat.messages[i]),
                  ),
          ),
          if (_chat.status != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                  Text(_chat.status!, style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          if (_chat.totalInputTokens > 0)
            Text(
              '이번 대화 토큰: 입력 ${_chat.totalInputTokens} · 출력 ${_chat.totalOutputTokens}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: CallbackShortcuts(
                      // Enter sends, Shift+Enter adds a line (desktop).
                      bindings: {const SingleActivator(LogicalKeyboardKey.enter): _send},
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          hintText: '한국어로 메시지를 입력하세요',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    icon: const Icon(Icons.send),
                    onPressed: _chat.busy ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatefulWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  bool _showEnglish = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final scheme = Theme.of(context).colorScheme;
    final bg = m.error
        ? scheme.errorContainer
        : m.fromUser
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest;

    return Align(
      alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(m.korean),
              if (m.english != null) ...[
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => setState(() => _showEnglish = !_showEnglish),
                  child: Text(
                    _showEnglish ? '영어 원문 숨기기' : '영어 원문 보기',
                    style: TextStyle(fontSize: 12, color: scheme.primary),
                  ),
                ),
                if (_showEnglish)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: SelectableText(
                      m.english!,
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
