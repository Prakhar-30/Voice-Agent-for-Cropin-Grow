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
  bool _hold = false;
  bool _releasing = false;
  bool _starting = false;
  bool _releaseRequested = false;
  DateTime _lastSegmentAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get active => _turn != null && !_turn!.isCompleted;

  /// Why the last turn ended (for diagnostics): released, silence,
  /// max-turn, cancelled, or the engine's own stop reason.
  String lastEndReason = '';

  String get transcript => [..._segments, if (_current.isNotEmpty) _current].join(' ').trim();

  /// Listens until the user finishes a turn. Returns null when cancelled or
  /// the user said nothing.
  ///
  /// With [hold] (push-to-talk) the turn never ends on silence: it lasts
  /// until [release] (the user lets go of the mic) or [endpointer.maxTurn].
  Future<Utterance?> listenTurn({required String localeId, List<String> phrases = const [], bool hold = false}) async {
    _releaseRequested = false;
    _starting = true;
    await cancel();
    _hold = hold;
    _releasing = false;
    lastEndReason = '';
    _locale = localeId;
    _phrases = phrases;
    _segments.clear();
    _confidences.clear();
    _current = '';
    _restarts = 0;
    _turn = Completer<Utterance?>();
    _sub = engine.events.listen(_onEvent);
    _max = Timer(endpointer.maxTurn, () {
      lastEndReason = 'max-turn';
      finish();
    });
    _armSilence();
    final turn = _turn!;
    await engine.start(localeId: _locale, phrases: _phrases);
    _starting = false;
    if (_releaseRequested) unawaited(release()); // let go while starting up
    return turn.future;
  }

  /// The user let go of the mic: stop recording, wait briefly for the
  /// recogniser's last words, and end the turn with exactly what was said.
  Future<void> release({Duration grace = const Duration(milliseconds: 1200)}) async {
    if (_starting) {
      _releaseRequested = true;
      return;
    }
    if (!active || _releasing) return;
    _releasing = true;
    lastEndReason = 'released';
    _silence?.cancel();
    final t = _turn!;
    await engine.stop();
    await Future.any([t.future, Future<void>.delayed(grace)]);
    if (active) await finish(stopEngine: false);
  }

  /// User tapped "done" - finish with what we have.
  Future<void> finish({bool stopEngine = true}) async {
    if (!active) return;
    final text = TurnEndpointer.stripFillers(transcript);
    final conf = _confidences.isEmpty
        ? -1.0
        : _confidences.reduce((a, b) => a + b) / _confidences.length;
    _complete(text.isEmpty ? null : Utterance(text, conf));
    if (stopEngine) await engine.stop();
  }

  Future<void> cancel() async {
    if (active) {
      lastEndReason = 'cancelled';
      _complete(null);
    }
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
    if (_hold) return; // push-to-talk: only releasing the mic ends the turn
    _silence = Timer(endpointer.silenceAllowance(transcript), () {
      lastEndReason = 'silence';
      finish();
    });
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
        if (_releasing) {
          _current = '';
          finish(stopEngine: false);
          return;
        }
        _current = '';
        _partial.add(transcript);
        _armSilence();
      case SoundLevel(:final level):
        _level.add(level);
        // Someone is still talking even if no words are decoded yet.
        if (level >= voiceThreshold) _armSilence();
      case EngineStopped(:final permanent, :final reason):
        if (permanent) {
          lastEndReason = 'engine: $reason';
          finish();
          return;
        }
        if (_releasing) {
          // The last words can trail the stop signal by a moment.
          _silence?.cancel();
          _silence = Timer(const Duration(milliseconds: 300), () => finish(stopEngine: false));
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
    if (active && !_releasing) {
      await engine.start(localeId: _locale, phrases: _phrases);
      if (_releasing) await engine.stop(); // let go while restarting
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
