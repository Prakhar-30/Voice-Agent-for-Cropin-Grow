import 'dart:math' as math;
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import 'asr_models.dart';

/// One streaming recognition session over an on-device sherpa-onnx model.
///
/// The model's own endpointing is switched off: the session runs until the
/// app calls [finish]. When the speaker has finished is decided by
/// [TurnEndpointer], which knows about "umm…" and dangling words, so a pause
/// to think never ends the turn.
class StreamingDecoder {
  StreamingDecoder._(this._recognizer) : _stream = _recognizer.createStream();

  static bool _bindingsReady = false;

  /// Loads the model in [modelDir] (the extracted archive folder).
  /// [libraryPath] (a folder) is only for tests on a desktop host; apps resolve the
  /// bundled native library themselves.
  static Future<StreamingDecoder> load(AsrModelSpec spec, String modelDir, {int threads = 2, String? libraryPath}) async {
    if (!_bindingsReady) {
      await so.initBindingsAsync(libraryPath);
      _bindingsReady = true;
    }
    String p(String f) => '$modelDir/$f';
    final recognizer = so.OnlineRecognizer(so.OnlineRecognizerConfig(
      model: so.OnlineModelConfig(
        transducer: so.OnlineTransducerModelConfig(encoder: p(spec.encoder), decoder: p(spec.decoder), joiner: p(spec.joiner)),
        tokens: p(spec.tokens),
        modelType: spec.modelType,
        numThreads: threads,
        debug: false,
      ),
      enableEndpoint: false,
    ));
    return StreamingDecoder._(recognizer);
  }

  static const sampleRate = 16000;

  final so.OnlineRecognizer _recognizer;
  so.OnlineStream _stream;
  String _text = '';

  /// Everything recognised so far in this session.
  String get text => _text;

  /// Feeds 16 kHz mono samples in -1..1. Returns the updated transcript
  /// when it changed, otherwise null.
  String? accept(Float32List samples) {
    _stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
    return _drain();
  }

  /// Flushes the audio still buffered and returns the final transcript.
  String finish() {
    // Trailing padding lets the model emit the last word.
    _stream.acceptWaveform(samples: Float32List(sampleRate * 2), sampleRate: sampleRate);
    _stream.inputFinished();
    _drain();
    return _text;
  }

  /// Starts a fresh session on the same loaded model.
  void reset() {
    _stream.free();
    _stream = _recognizer.createStream();
    _text = '';
  }

  void dispose() {
    _stream.free();
    _recognizer.free();
  }

  String? _drain() {
    while (_recognizer.isReady(_stream)) {
      _recognizer.decode(_stream);
    }
    final t = _recognizer.getResult(_stream).text.trim().toLowerCase();
    if (t == _text) return null;
    _text = t;
    return t;
  }

  /// PCM16 little-endian bytes -> float samples.
  static Float32List pcm16ToFloat(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final out = Float32List(bytes.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  /// 0..1 loudness for the voice-activity hint (RMS on a dB scale).
  static double level(Float32List samples) {
    if (samples.isEmpty) return 0;
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    final rms = math.sqrt(sum / samples.length);
    if (rms <= 1e-5) return 0;
    final db = 20 * math.log(rms) / math.ln10; // -100 .. 0
    return ((db + 60) / 50).clamp(0.0, 1.0);
  }
}
