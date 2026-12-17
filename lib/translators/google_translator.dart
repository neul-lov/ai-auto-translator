import 'dart:convert';

import 'package:http/http.dart' as http;

import 'translator.dart';

/// Google Cloud Translation API (Basic, v2) with an API key.
class GoogleTranslator implements Translator {
  GoogleTranslator(this.apiKey, {http.Client? client}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  @override
  Future<String> translate(String text, {required Lang from, required Lang to}) async {
    final res = await _client.post(
      // 키는 주소가 아닌 헤더로 (주소는 로그와 오류 메시지에 남기 쉽다)
      Uri.https('translation.googleapis.com', '/language/translate/v2'),
      headers: {'Content-Type': 'application/json', 'X-Goog-Api-Key': apiKey},
      body: jsonEncode({
        'q': text,
        'source': from.name,
        'target': to.name,
        'format': 'text',
      }),
    );
    if (res.statusCode != 200) {
      throw TranslationException('Google 번역 오류 ${res.statusCode}: ${utf8.decode(res.bodyBytes)}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return (data['data']['translations'] as List).first['translatedText'] as String;
  }
}
