import 'package:shared_preferences/shared_preferences.dart';

enum TranslatorKind { deepl, google, local }

extension TranslatorKindLabel on TranslatorKind {
  String get label => switch (this) {
        TranslatorKind.deepl => 'DeepL',
        TranslatorKind.google => 'Google 번역',
        TranslatorKind.local => '로컬 NLLB 서버',
      };
}

/// Claude models offered in settings. Opus 5.5 is the default.
const claudeModels = <String, String>{
  'claude-opus-5-5': 'Claude Opus 5.5 (기본, 가장 똑똑함)',
  'claude-sonnet-5-5': 'Claude Sonnet 5.5 (빠르고 저렴)',
  'claude-haiku-5-5': 'Claude Haiku 5.5 (가장 저렴)',
};

const effortLevels = ['low', 'medium', 'high', 'xhigh', 'max'];

class AppSettings {
  AppSettings({
    this.claudeApiKey = '',
    this.claudeModel = 'claude-opus-5-5',
    this.effort = 'medium',
    this.translator = TranslatorKind.deepl,
    this.deeplApiKey = '',
    this.googleApiKey = '',
    this.localServerUrl = 'http://127.0.0.1:8765',
  });

  String claudeApiKey;
  String claudeModel;
  String effort;
  TranslatorKind translator;
  String deeplApiKey;
  String googleApiKey;
  String localServerUrl;

  /// 설정 화면에서 고치는 동안 쓸 복사본 (저장 전에 뒤로 가면 원래 설정이 그대로 남게).
  AppSettings copy() => AppSettings(
        claudeApiKey: claudeApiKey,
        claudeModel: claudeModel,
        effort: effort,
        translator: translator,
        deeplApiKey: deeplApiKey,
        googleApiKey: googleApiKey,
        localServerUrl: localServerUrl,
      );

  bool get isReady {
    if (claudeApiKey.isEmpty) return false;
    return switch (translator) {
      TranslatorKind.deepl => deeplApiKey.isNotEmpty,
      TranslatorKind.google => googleApiKey.isNotEmpty,
      TranslatorKind.local => localServerUrl.isNotEmpty,
    };
  }

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      claudeApiKey: p.getString('claudeApiKey') ?? '',
      claudeModel: p.getString('claudeModel') ?? 'claude-opus-5-5',
      effort: p.getString('effort') ?? 'medium',
      translator: TranslatorKind.values.firstWhere(
        (k) => k.name == p.getString('translator'),
        orElse: () => TranslatorKind.deepl,
      ),
      deeplApiKey: p.getString('deeplApiKey') ?? '',
      googleApiKey: p.getString('googleApiKey') ?? '',
      localServerUrl: p.getString('localServerUrl') ?? 'http://127.0.0.1:8765',
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('claudeApiKey', claudeApiKey);
    await p.setString('claudeModel', claudeModel);
    await p.setString('effort', effort);
    await p.setString('translator', translator.name);
    await p.setString('deeplApiKey', deeplApiKey);
    await p.setString('googleApiKey', googleApiKey);
    await p.setString('localServerUrl', localServerUrl);
  }
}
