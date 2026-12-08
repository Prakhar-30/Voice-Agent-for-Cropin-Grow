import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'speech_engine.dart';

/// Platform recogniser via `speech_to_text`.
///
/// Android's SpeechRecognizer ends a session after ~1-2 s of silence no
/// matter what `pauseFor` says, and reports `error_speech_timeout` /
/// `error_no_match` when the user hesitates. Those are surfaced as
/// non-permanent [EngineStopped] events so [ContinuousListener] can restart
/// immediately and stitch the text together.
class DeviceSpeechEngine implements SpeechEngine {
  final SpeechToText _stt = SpeechToText();
  final _ctrl = StreamController<SpeechEvent>.broadcast();
  bool _ready = false;

  static const _permanentErrors = {
    'error_permission', 'error_insufficient_permissions',
    'error_language_not_supported', 'error_language_unavailable',
    'error_recognizer_busy_permanent',
  };

  @override
  Stream<SpeechEvent> get events => _ctrl.stream;

  @override
  bool get isListening => _stt.isListening;

  @override
  Future<bool> initialize() async {
    if (_ready) return true;
    _ready = await _stt.initialize(
      onStatus: (s) {
        if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) {
          _ctrl.add(EngineStopped(s));
        }
      },
      onError: (SpeechRecognitionError e) => _ctrl.add(EngineStopped(
        e.errorMsg,
        isError: true,
        permanent: _permanentErrors.contains(e.errorMsg),
      )),
    );
    return _ready;
  }

  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    if (!_ready && !await initialize()) {
      _ctrl.add(const EngineStopped('unavailable', isError: true, permanent: true));
      return;
    }
    await _stt.listen(
      onResult: (SpeechRecognitionResult r) {
        if (r.finalResult) {
          _ctrl.add(FinalResult(r.recognizedWords, r.hasConfidenceRating ? r.confidence : -1));
        } else {
          _ctrl.add(PartialResult(r.recognizedWords));
        }
      },
      onSoundLevelChange: (db) {
        // Android reports roughly -2..10 dB, iOS 0..~60; normalise to 0..1.
        final v = db <= 0 ? 0.0 : (db > 12 ? (db / 60) : (db / 10));
        _ctrl.add(SoundLevel(v.clamp(0, 1).toDouble()));
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(minutes: 2),
        pauseFor: const Duration(seconds: 8),
        contextualPhrases: phrases.isEmpty ? null : phrases,
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
        onDevice: false,
        autoPunctuation: false,
        enableHapticFeedback: false,
      ),
    );
  }

  @override
  Future<void> stop() => _stt.stop();

  @override
  Future<void> cancel() => _stt.cancel();

  @override
  Future<List<String>> availableLocales() async {
    if (!_ready && !await initialize()) return [];
    final l = await _stt.locales();
    return l.map((e) => e.localeId).toList();
  }
}

class FlutterTtsSpeaker implements Speaker {
  FlutterTtsSpeaker() {
    _tts.setStartHandler(() => _speaking = true);
    _tts.setCompletionHandler(() => _speaking = false);
    _tts.setCancelHandler(() => _speaking = false);
    _tts.setErrorHandler((_) => _speaking = false);
    _tts.awaitSpeakCompletion(true);
    _tts.setSpeechRate(0.48);
  }

  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;

  @override
  bool get isSpeaking => _speaking;

  @override
  Future<void> speak(String text, {required String localeId}) async {
    await _tts.setLanguage(localeId.replaceAll('_', '-'));
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    _speaking = false;
    await _tts.stop();
  }

  @override
  Future<bool> supportsLocale(String localeId) async {
    final ok = await _tts.isLanguageAvailable(localeId.replaceAll('_', '-'));
    return ok == true;
  }
}
