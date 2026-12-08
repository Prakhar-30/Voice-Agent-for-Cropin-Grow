import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'app/app_state.dart';
import 'theme/grow_theme.dart';
import 'voice/agent/voice_agent.dart';
import 'voice/language/language_pack_manager.dart';
import 'voice/speech/device_speech_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(GrowTheme.overlay);
  final app = AppState();
  final agent = VoiceAgent(
    app: app,
    engine: DeviceSpeechEngine(),
    speaker: FlutterTtsSpeaker(),
    languages: LanguagePackManager(),
  );
  if (kDebugMode) debugPrint('Cropin Grow voice agent ready');
  runApp(CropinGrowApp(app: app, agent: agent));
}
