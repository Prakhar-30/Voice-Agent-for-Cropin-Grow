import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'speech_engine.dart';

/// Platform recogniser via `speech_to_text`.
///
/// Android's SpeechRecognizer ends a session after ~1-2 s of silence no
/// matter what `pauseFor` says, and reports `error_speech_timeout` /
/// `error_no_match` when the user hesitates. Each session is reported as
/// ended exactly once, as a non-permanent [EngineStopped], so
/// [ContinuousListener] can restart and stitch the text together.
///
/// Android sends "notListening", then the final words, then "done" (and an
/// error may come instead of, or as well as, either). Reporting the end on
/// the first of those signals used to duplicate words ("add a farmer add a
/// farmer") or restart the recogniser a second time while the user was
/// still talking. Now the end is reported once per session, after a short
/// grace period so the final words arrive first, and signals from an old
/// session are ignored.
class DeviceSpeechEngine implements SpeechEngine {
  final SpeechToText _stt = SpeechToText();
  final _ctrl = StreamController<SpeechEvent>.broadcast();
  bool _ready = false;

  int _session = 0;
  bool _ended = true;
  bool _gotFinal = false;
  Timer? _endTimer;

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
        if (s == SpeechToText.doneStatus) {
          _endSession(s, delay: _gotFinal ? Duration.zero : const Duration(milliseconds: 250));
        } else if (s == SpeechToText.notListeningStatus) {
          // The final words usually follow; wait for them (or for "done").
          _endSession(s, delay: const Duration(milliseconds: 700));
        }
      },
      onError: (SpeechRecognitionError e) {
        final permanent = _permanentErrors.contains(e.errorMsg);
        _endSession(e.errorMsg, isError: true, permanent: permanent, delay: permanent ? Duration.zero : const Duration(milliseconds: 250));
      },
    );
    return _ready;
  }

  void _endSession(String reason, {bool isError = false, bool permanent = false, required Duration delay}) {
    if (_ended) return;
    final id = _session;
    _endTimer?.cancel();
    void emit() {
      if (_ended || id != _session) return;
      _ended = true;
      _ctrl.add(EngineStopped(reason, isError: isError, permanent: permanent));
    }

    if (delay == Duration.zero) {
      emit();
    } else {
      _endTimer = Timer(delay, emit);
    }
  }

  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    if (!_ready && !await initialize()) {
      _ctrl.add(const EngineStopped('unavailable', isError: true, permanent: true));
      return;
    }
    _endTimer?.cancel();
    final id = ++_session;
    _ended = false;
    _gotFinal = false;
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) {
          if (id != _session) return;
          if (r.finalResult) {
            if (_gotFinal) return;
            _gotFinal = true;
            _ctrl.add(FinalResult(r.recognizedWords, r.hasConfidenceRating ? r.confidence : -1));
            // The session is over once its final words are in.
            if (!_stt.isListening) _endSession('final', delay: const Duration(milliseconds: 150));
          } else {
            _ctrl.add(PartialResult(r.recognizedWords));
          }
        },
        onSoundLevelChange: (db) {
          if (id != _session) return;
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
    } catch (e) {
      _endSession('start failed: $e', isError: true, delay: const Duration(milliseconds: 300));
    }
  }

  @override
  Future<void> stop() async {
    _endTimer?.cancel();
    await _stt.stop();
  }

  @override
  Future<void> cancel() async {
    _endTimer?.cancel();
    _session++;
    _ended = true;
    await _stt.cancel();
  }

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
    _tts.setCompletionHandler(_done);
    _tts.setCancelHandler(_done);
    _tts.setErrorHandler((msg) {
      debugPrint('TTS error: $msg');
      _done();
    });
    _setup = _init();
  }

  final FlutterTts _tts = FlutterTts();
  late final Future<void> _setup;
  bool _speaking = false;
  Completer<void>? _utterance;
  String? _voiceLocale;
  String? _setLocale;

  Future<void> _init() async {
    try {
      // Completion is tracked with our own handlers and a time limit, so a
      // phone whose engine never reports "done" can't freeze the assistant.
      await _tts.awaitSpeakCompletion(false);
      if (!kIsWeb && Platform.isAndroid) {
        final engines = (await _tts.getEngines as List?)?.map((e) => '$e').toList() ?? const [];
        if (engines.contains('com.google.android.tts')) await _tts.setEngine('com.google.android.tts');
      }
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS setup failed: $e');
    }
  }

  void _done() {
    _speaking = false;
    final c = _utterance;
    _utterance = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  /// The requested locale if the phone has a voice for it, else the closest
  /// one (en-IN -> en-US -> en-GB), else the phone's default voice.
  Future<void> _useLocale(String localeId) async {
    if (_setLocale == localeId) return;
    _setLocale = localeId;
    final want = localeId.replaceAll('_', '-');
    final lang = want.split('-').first;
    final candidates = [want, if (lang == 'en') ...['en-US', 'en-GB'], lang];
    for (final c in candidates) {
      try {
        if (await _tts.isLanguageAvailable(c) == true) {
          await _tts.setLanguage(c);
          _voiceLocale = c;
          return;
        }
      } catch (_) {}
    }
    _voiceLocale = null; // leave the phone's default voice
  }

  @override
  bool get isSpeaking => _speaking;

  @override
  Future<void> speak(String text, {required String localeId}) async {
    if (text.trim().isEmpty) return;
    await _setup;
    await _useLocale(localeId);
    _done(); // finish any previous utterance
    final c = Completer<void>();
    _utterance = c;
    _speaking = true;
    try {
      final r = await _tts.speak(text);
      if (r != 1 && r != null) {
        debugPrint('TTS refused to speak ($r), voice $_voiceLocale');
        _done();
        return;
      }
    } catch (e) {
      debugPrint('TTS speak failed: $e');
      _done();
      return;
    }
    // About 13 characters a second at normal speed, plus start-up time.
    final limit = Duration(milliseconds: 2500 + text.length * 85);
    await c.future.timeout(limit, onTimeout: () {
      debugPrint('TTS did not report completion; carrying on');
      _done();
    });
  }

  @override
  Future<void> stop() async {
    _done();
    try {
      await _tts.stop();
    } catch (_) {}
  }

  @override
  Future<bool> supportsLocale(String localeId) async {
    final ok = await _tts.isLanguageAvailable(localeId.replaceAll('_', '-'));
    return ok == true;
  }
}
