import 'dart:async';

import 'speech_engine.dart';
import 'turn_endpointer.dart';

/// A finished user turn.
class Utterance {
  const Utterance(this.text, this.confidence);
  final String text;
  final double confidence;
}

/// Keeps the microphone "open" for a whole user turn on top of any
/// [SpeechEngine], however often the engine itself stops.
///
///  engine session 1: "farmer name ramesh"      (platform timeout)
///  engine session 2: "umm mobile number"       (platform timeout)
///  engine session 3: "nine eight four five..." -> silence > allowance
///  => one Utterance: "farmer name ramesh mobile number 9845..."
class ContinuousListener {
  ContinuousListener(this.engine, {TurnEndpointer? endpointer, this.voiceThreshold = 0.25})
      : endpointer = endpointer ?? TurnEndpointer();

  final SpeechEngine engine;
  final TurnEndpointer endpointer;
  final double voiceThreshold;

  final _partial = StreamController<String>.broadcast();
  final _level = StreamController<double>.broadcast();

  /// Live transcript of the current turn (all segments + current partial).
  Stream<String> get partials => _partial.stream;

  /// Normalised mic level for the waveform.
  Stream<double> get levels => _level.stream;

  StreamSubscription<SpeechEvent>? _sub;
  Completer<Utterance?>? _turn;
  final _segments = <String>[];
  final _confidences = <double>[];
  String _current = '';
  Timer? _silence;
  Timer? _max;
  String _locale = 'en_IN';
  List<String> _phrases = const [];
  int _restarts = 0;
  bool _restarting = false;
  DateTime _lastSegmentAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get active => _turn != null && !_turn!.isCompleted;

  String get transcript => [..._segments, if (_current.isNotEmpty) _current].join(' ').trim();

  /// Listens until the user finishes a turn. Returns null when cancelled or
  /// the user said nothing.
  Future<Utterance?> listenTurn({required String localeId, List<String> phrases = const []}) async {
    await cancel();
    _locale = localeId;
    _phrases = phrases;
    _segments.clear();
    _confidences.clear();
    _current = '';
    _restarts = 0;
    _turn = Completer<Utterance?>();
    _sub = engine.events.listen(_onEvent);
    _max = Timer(endpointer.maxTurn, finish);
    _armSilence();
    await engine.start(localeId: _locale, phrases: _phrases);
    return _turn!.future;
  }

  /// User tapped "done" - finish with what we have.
  Future<void> finish() async {
    if (!active) return;
    final text = TurnEndpointer.stripFillers(transcript);
    final conf = _confidences.isEmpty
        ? -1.0
        : _confidences.reduce((a, b) => a + b) / _confidences.length;
    _complete(text.isEmpty ? null : Utterance(text, conf));
    await engine.stop();
  }

  Future<void> cancel() async {
    if (active) _complete(null);
    await engine.cancel();
  }

  void _complete(Utterance? u) {
    _silence?.cancel();
    _max?.cancel();
    _sub?.cancel();
    _sub = null;
    final t = _turn;
    _turn = null;
    if (t != null && !t.isCompleted) t.complete(u);
  }

  void _armSilence() {
    _silence?.cancel();
    _silence = Timer(endpointer.silenceAllowance(transcript), finish);
  }

  void _onEvent(SpeechEvent e) {
    if (!active) return;
    switch (e) {
      case PartialResult(:final text):
        _current = text;
        _partial.add(transcript);
        _armSilence();
      case FinalResult(:final text, :final confidence):
        final words = text.trim();
        // The same words reported twice by the platform (once as the
        // flushed partial, once as the final) must not be doubled.
        final repeat = _segments.isNotEmpty &&
            _current.isEmpty &&
            _segments.last.toLowerCase() == words.toLowerCase() &&
            DateTime.now().difference(_lastSegmentAt) < const Duration(milliseconds: 1500);
        if (words.isNotEmpty && !repeat) {
          _segments.add(words);
          _lastSegmentAt = DateTime.now();
          if (confidence > 0) _confidences.add(confidence);
        }
        _current = '';
        _partial.add(transcript);
        _armSilence();
      case SoundLevel(:final level):
        _level.add(level);
        // Someone is still talking even if no words are decoded yet.
        if (level >= voiceThreshold) _armSilence();
      case EngineStopped(:final permanent):
        if (permanent) {
          finish();
          return;
        }
        // Flush a dangling partial as a segment, then restart instantly.
        if (_current.trim().isNotEmpty) {
          _segments.add(_current.trim());
          _lastSegmentAt = DateTime.now();
          _current = '';
        }
        // The phone hears nothing while the recogniser restarts, so that
        // gap must not count as the user's silence.
        _silence?.cancel();
        _restart();
    }
  }

  Future<void> _restart() async {
    if (_restarting || !active) return;
    _restarting = true;
    _restarts++;
    // Small back-off only if the engine keeps failing instantly.
    if (_restarts > 3) await Future<void>.delayed(Duration(milliseconds: 120 * (_restarts - 3).clamp(1, 5)));
    if (active) {
      await engine.start(localeId: _locale, phrases: _phrases);
      if (active) _armSilence();
    }
    _restarting = false;
  }

  void dispose() {
    _complete(null);
    _partial.close();
    _level.close();
  }
}
