import 'dart:convert';

import 'package:http/http.dart' as http;

import 'translator.dart';

/// DeepL API. Free-plan keys end with ":fx" and use the api-free host.
class DeepLTranslator implements Translator {
  DeepLTranslator(this.apiKey, {http.Client? client}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  Uri get _endpoint => Uri.parse(apiKey.endsWith(':fx')
      ? 'https://api-free.deepl.com/v2/translate'
      : 'https://api.deepl.com/v2/translate');

  @override
  Future<String> translate(String text, {required Lang from, required Lang to}) async {
    final res = await _client.post(
      _endpoint,
      headers: {
        'Authorization': 'DeepL-Auth-Key $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'text': [text],
        'source_lang': from == Lang.ko ? 'KO' : 'EN',
        'target_lang': to == Lang.ko ? 'KO' : 'EN-US',
        'preserve_formatting': true,
      }),
    );
    if (res.statusCode != 200) {
      throw TranslationException('DeepL 오류 ${res.statusCode}: ${utf8.decode(res.bodyBytes)}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return (data['translations'] as List).first['text'] as String;
  }
}
