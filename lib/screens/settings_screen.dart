import 'package:flutter/material.dart';

import '../models/settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppSettings s = widget.settings.copy();
  late final _claudeKey = TextEditingController(text: s.claudeApiKey);
  late final _deeplKey = TextEditingController(text: s.deeplApiKey);
  late final _googleKey = TextEditingController(text: s.googleApiKey);
  late final _localUrl = TextEditingController(text: s.localServerUrl);

  @override
  void dispose() {
    for (final c in [_claudeKey, _deeplKey, _googleKey, _localUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    s
      ..claudeApiKey = _claudeKey.text.trim()
      ..deeplApiKey = _deeplKey.text.trim()
      ..googleApiKey = _googleKey.text.trim()
      ..localServerUrl = _localUrl.text.trim();
    await s.save();
    if (mounted) Navigator.of(context).pop(s);
  }

  Widget _keyField(TextEditingController c, String label, {String? helper, bool secret = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: c,
        obscureText: secret,
        autocorrect: false,
        decoration: InputDecoration(labelText: label, helperText: helper, border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
        actions: [TextButton(onPressed: _save, child: const Text('저장'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Claude', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _keyField(_claudeKey, 'Claude API 키', helper: 'console.anthropic.com 에서 발급'),
          DropdownButtonFormField<String>(
            initialValue: s.claudeModel,
            decoration: const InputDecoration(labelText: '모델', border: OutlineInputBorder()),
            items: [
              for (final e in claudeModels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => s.claudeModel = v!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: s.effort,
            decoration: const InputDecoration(
              labelText: '생각 깊이 (effort)',
              helperText: '낮을수록 토큰을 덜 써요',
              border: OutlineInputBorder(),
            ),
            items: [for (final e in effortLevels) DropdownMenuItem(value: e, child: Text(e))],
            onChanged: (v) => setState(() => s.effort = v!),
          ),
          const SizedBox(height: 28),
          Text('번역기', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          RadioGroup<TranslatorKind>(
            groupValue: s.translator,
            onChanged: (v) => setState(() => s.translator = v!),
            child: Column(
              children: [
                for (final k in TranslatorKind.values)
                  RadioListTile<TranslatorKind>(
                    value: k,
                    title: Text(k.label),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          switch (s.translator) {
            TranslatorKind.deepl => _keyField(_deeplKey, 'DeepL API 키', helper: '무료 키(:fx로 끝남)도 사용 가능'),
            TranslatorKind.google => _keyField(_googleKey, 'Google Cloud Translation API 키'),
            TranslatorKind.local => _keyField(_localUrl, '로컬 NLLB 서버 주소',
                helper: 'tools/nllb_server 를 실행한 컴퓨터의 주소', secret: false),
          },
        ],
      ),
    );
  }
}
