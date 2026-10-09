import 'dart:convert';

import 'package:http/http.dart' as http;

import 'translator.dart';

/// Free, offline translation through the bundled NLLB server
/// (tools/nllb_server/server.py) running on this computer or your network.
class LocalTranslator implements Translator {
  LocalTranslator(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<String> translate(String text, {required Lang from, required Lang to}) async {
    final http.Response res;
    try {
      res = await _client.post(
        Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/translate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text, 'source': from.name, 'target': to.name}),
      );
    } catch (e) {
      throw TranslationException('로컬 번역 서버($baseUrl)에 연결할 수 없어요. 서버가 켜져 있는지 확인해 주세요.');
    }
    if (res.statusCode != 200) {
      throw TranslationException('로컬 번역 오류 ${res.statusCode}: ${utf8.decode(res.bodyBytes)}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return data['translation'] as String;
  }
}
