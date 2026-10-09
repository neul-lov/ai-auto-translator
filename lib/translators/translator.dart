import '../models/settings.dart';
import 'deepl_translator.dart';
import 'google_translator.dart';
import 'local_translator.dart';

enum Lang { ko, en }

class TranslationException implements Exception {
  TranslationException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class Translator {
  Future<String> translate(String text, {required Lang from, required Lang to});

  static Translator fromSettings(AppSettings s) => switch (s.translator) {
        TranslatorKind.deepl => DeepLTranslator(s.deeplApiKey),
        TranslatorKind.google => GoogleTranslator(s.googleApiKey),
        TranslatorKind.local => LocalTranslator(s.localServerUrl),
      };
}

/// Translates prose but leaves fenced code blocks (```...```) and inline
/// code (`...`) untouched, since translators mangle code.
Future<String> translatePreservingCode(
  Translator t,
  String text, {
  required Lang from,
  required Lang to,
}) async {
  final fence = RegExp(r'```[\s\S]*?```');
  final out = StringBuffer();
  var last = 0;
  for (final m in fence.allMatches(text)) {
    out.write(await _translateProse(t, text.substring(last, m.start), from, to));
    out.write(m.group(0));
    last = m.end;
  }
  out.write(await _translateProse(t, text.substring(last), from, to));
  return out.toString();
}

Future<String> _translateProse(Translator t, String text, Lang from, Lang to) async {
  if (text.trim().isEmpty) return text;
  // Swap inline code for placeholders the translator will keep as-is.
  final inline = RegExp(r'`[^`\n]+`');
  final saved = <String>[];
  final masked = text.replaceAllMapped(inline, (m) {
    saved.add(m.group(0)!);
    return '[[C${saved.length - 1}]]';
  });
  // Keep surrounding whitespace so paragraphs around code blocks stay intact.
  final lead = RegExp(r'^\s*').firstMatch(masked)!.group(0)!;
  final trail = RegExp(r'\s*$').firstMatch(masked)!.group(0)!;
  var translated = await t.translate(masked.trim(), from: from, to: to);
  for (var i = 0; i < saved.length; i++) {
    translated = translated.replaceAll(RegExp('\\[\\[\\s*C$i\\s*\\]\\]'), saved[i]);
  }
  return '$lead$translated$trail';
}
