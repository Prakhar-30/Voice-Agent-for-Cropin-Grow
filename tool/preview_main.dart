// Dev-only entry point for screenshot checks against the reference screens.
//   flutter build web -t tool/preview_main.dart --no-web-resources-cdn
//   open  /?cmd=open assets|open begur plot 4   (commands run in order)
//   add   &panel=1 to leave the assistant panel open.
import 'package:cropin_grow_voice/app.dart';
import 'package:cropin_grow_voice/app/app_state.dart';
import 'package:cropin_grow_voice/voice/agent/voice_agent.dart';
import 'package:cropin_grow_voice/voice/language/language_pack_manager.dart';
import 'package:cropin_grow_voice/voice/speech/speech_engine.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState();
  final agent = VoiceAgent(
    app: app,
    engine: ManualSpeechEngine(),
    speaker: SilentSpeaker(),
    languages: LanguagePackManager(downloader: SimulatedPackDownloader()),
  );
  runApp(CropinGrowApp(app: app, agent: agent));
  final q = Uri.base.queryParameters;
  final cmds = (q['cmd'] ?? '').split('|').where((c) => c.trim().isNotEmpty);
  await Future<void>.delayed(const Duration(milliseconds: 800));
  for (final c in cmds) {
    await agent.handle(c, 0.95);
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }
  if (q['panel'] != '1') await agent.close();
}
