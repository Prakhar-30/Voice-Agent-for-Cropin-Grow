import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app/app_state.dart';
import 'theme/grow_theme.dart';
import 'voice/agent/voice_agent.dart';
import 'voice/language/language_pack_manager.dart';
import 'voice/speech/asr_model_store.dart';
import 'voice/speech/device_speech_engine.dart';
import 'voice/speech/on_device_speech_engine.dart';
import 'voice/speech/speech_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(GrowTheme.overlay);
  final app = AppState();

  // Phones: on-device streaming model when downloaded (offline, never stops
  // on silence), otherwise the platform recogniser behind the same
  // continuous listener. Web: platform recogniser only.
  final mobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  final models = mobile ? AsrModelStore(getApplicationSupportDirectory) : null;
  final SpeechEngine engine = models == null
      ? DeviceSpeechEngine()
      : HybridSpeechEngine(onDevice: OnDeviceSpeechEngine(models), platform: DeviceSpeechEngine());
  final languages = LanguagePackManager(
    speechModels: models,
    packStore: mobile ? PackStore(getApplicationSupportDirectory) : null,
  )
    ..restoreSaved()
    ..refreshOfflineSpeech();

  final agent = VoiceAgent(app: app, engine: engine, speaker: FlutterTtsSpeaker(), languages: languages);
  if (kDebugMode) debugPrint('Cropin Grow voice agent ready');
  runApp(CropinGrowApp(app: app, agent: agent));
}
