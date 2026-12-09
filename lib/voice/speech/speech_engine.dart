import 'dart:async';

/// Low-level events from a speech recogniser.
sealed class SpeechEvent {
  const SpeechEvent();
}

class PartialResult extends SpeechEvent {
  const PartialResult(this.text);
  final String text;
}

class FinalResult extends SpeechEvent {
  const FinalResult(this.text, this.confidence);
  final String text;

  /// 0..1, or <= 0 when the engine gives no estimate.
  final double confidence;
}

class SoundLevel extends SpeechEvent {
  const SoundLevel(this.level);

  /// Normalised 0..1 input level (voice-activity hint).
  final double level;
}

/// The engine stopped by itself (platform silence timeout, max duration,
/// "no match"). The continuous listener restarts it transparently.
class EngineStopped extends SpeechEvent {
  const EngineStopped(this.reason, {this.isError = false, this.permanent = false});
  final String reason;
  final bool isError;

  /// Mic permission denied / recogniser missing: restarting will not help.
  final bool permanent;
}

/// Anything that turns microphone audio into text.
///
/// Two implementations are planned:
///  * [DeviceSpeechEngine] - the platform recogniser via `speech_to_text`
///    (Android SpeechRecognizer / iOS SFSpeechRecognizer). Ships today.
///  * An on-device streaming engine (e.g. sherpa-onnx / Vosk with the model
///    delivered inside a language pack). It never stops on silence, which
///    removes the cut-off problem entirely and works offline in the field.
abstract class SpeechEngine {
  Stream<SpeechEvent> get events;
  Future<bool> initialize();
  /// [phrases] biases recognition toward domain words (farmer and plot
  /// names, field labels) where the engine supports it.
  Future<void> start({required String localeId, List<String> phrases = const []});
  Future<void> stop();
  Future<void> cancel();
  bool get isListening;

  /// Locales the engine can recognise right now (e.g. "hi_IN").
  Future<List<String>> availableLocales();
}

/// Text-to-speech output.
abstract class Speaker {
  Future<void> speak(String text, {required String localeId});
  Future<void> stop();
  bool get isSpeaking;
  Future<bool> supportsLocale(String localeId);
}

/// Engine used in tests and on platforms without a recogniser: the user
/// types, and the text is fed through the same pipeline.
class ManualSpeechEngine implements SpeechEngine {
  final _ctrl = StreamController<SpeechEvent>.broadcast();
  bool _listening = false;

  @override
  Stream<SpeechEvent> get events => _ctrl.stream;
  @override
  Future<bool> initialize() async => true;
  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async => _listening = true;
  @override
  Future<void> stop() async {
    _listening = false;
    _ctrl.add(const EngineStopped('stopped'));
  }

  @override
  Future<void> cancel() async => _listening = false;
  @override
  bool get isListening => _listening;
  @override
  Future<List<String>> availableLocales() async => ['en_IN'];

  void emitPartial(String t) => _ctrl.add(PartialResult(t));
  void emitFinal(String t, [double c = 0.9]) => _ctrl.add(FinalResult(t, c));
  void emitLevel(double l) => _ctrl.add(SoundLevel(l));
  void emitStopped(String reason, {bool permanent = false}) =>
      _ctrl.add(EngineStopped(reason, isError: permanent, permanent: permanent));
}

class SilentSpeaker implements Speaker {
  final spoken = <String>[];
  @override
  Future<void> speak(String text, {required String localeId}) async => spoken.add(text);
  @override
  Future<void> stop() async {}
  @override
  bool get isSpeaking => false;
  @override
  Future<bool> supportsLocale(String localeId) async => true;
}
