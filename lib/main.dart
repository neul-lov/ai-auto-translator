import 'package:flutter/material.dart';

import 'models/settings.dart';
import 'screens/chat_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  runApp(TranslatorApp(settings: settings));
}

class TranslatorApp extends StatelessWidget {
  const TranslatorApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI 자동 번역 채팅',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFD97757), useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFFD97757),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: ChatScreen(settings: settings),
    );
  }
}
