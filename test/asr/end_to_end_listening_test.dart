// End-to-end listening on the real on-device model, in real time:
//   synthesised speech (sherpa-onnx TTS) -> OnDeviceSpeechEngine
//   -> ContinuousListener + TurnEndpointer -> IntentParser.
// Only the microphone is replaced by the audio stream.
//
// Needs (skipped otherwise):
//   ASR_TEST_MODEL_DIR  extracted sherpa-onnx-streaming-zipformer-en-kroko-2025-08-06
//   TTS_TEST_MODEL_DIR  extracted vits-ljs (dictionary-based English voice)
//   SHERPA_ONNX_LIB_DIR folder with libsherpa-onnx-c-api.so for this host
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cropin_grow_voice/voice/nlu/intent.dart';
import 'package:cropin_grow_voice/voice/nlu/intent_parser.dart';
import 'package:cropin_grow_voice/voice/nlu/text_normalizer.dart';
import 'package:cropin_grow_voice/voice/speech/asr_model_store.dart';
import 'package:cropin_grow_voice/voice/speech/asr_models.dart';
import 'package:cropin_grow_voice/voice/speech/continuous_listener.dart';
import 'package:cropin_grow_voice/voice/speech/on_device_speech_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

class _DirStore extends AsrModelStore {
  _DirStore(this.dir) : super(() async => Directory.systemTemp);
  final String dir;
  @override
  Future<String> dirFor(AsrModelSpec spec) async => dir;
  @override
  Future<bool> isInstalled(AsrModelSpec spec) async => spec.languageCode == 'en';
}

void main() {
  final asr = Platform.environment['ASR_TEST_MODEL_DIR'];
  final tts = Platform.environment['TTS_TEST_MODEL_DIR'];
  final lib = Platform.environment['SHERPA_ONNX_LIB_DIR'];
  final skip = asr == null || tts == null || lib == null ? 'set ASR_TEST_MODEL_DIR, TTS_TEST_MODEL_DIR and SHERPA_ONNX_LIB_DIR' : null;

  late so.OfflineTts voice;

  Float32List say(String text) {
    final a = voice.generate(text: text);
    if (a.sampleRate == 16000) return a.samples;
    // Linear resample to 16 kHz.
    final ratio = a.sampleRate / 16000;
    final out = Float32List((a.samples.length / ratio).floor());
    for (var i = 0; i < out.length; i++) {
      final x = i * ratio;
      final j = x.floor();
      final k = (j + 1).clamp(0, a.samples.length - 1);
      out[i] = a.samples[j] + (a.samples[k] - a.samples[j]) * (x - j);
    }
    return out;
  }

  Float32List silence(double seconds) => Float32List((16000 * seconds).round());

  /// Streams [audio] as 100 ms PCM16 chunks at real-time pace, then keeps
  /// sending room silence like an open microphone.
  Future<Stream<Uint8List>> Function() mic(List<Float32List> parts) => () async {
        final all = Float32List(parts.fold(0, (n, p) => n + p.length));
        var o = 0;
        for (final p in parts) {
          all.setAll(o, p);
          o += p.length;
        }
        final ctrl = StreamController<Uint8List>();
        var pos = 0;
        Timer.periodic(const Duration(milliseconds: 100), (t) {
          if (ctrl.isClosed) return t.cancel();
          final chunk = Float32List(1600);
          for (var i = 0; i < 1600; i++) {
            chunk[i] = pos + i < all.length ? all[pos + i] : 0;
          }
          pos += 1600;
          final bytes = ByteData(3200);
          for (var i = 0; i < 1600; i++) {
            bytes.setInt16(i * 2, (chunk[i].clamp(-1, 1) * 32767).round(), Endian.little);
          }
          ctrl.add(bytes.buffer.asUint8List());
        });
        return ctrl.stream;
      };

  setUpAll(() async {
    if (skip != null) return;
    await so.initBindingsAsync(lib);
    voice = so.OfflineTts(so.OfflineTtsConfig(
      model: so.OfflineTtsModelConfig(
        vits: so.OfflineTtsVitsModelConfig(
          model: '$tts/vits-ljs.onnx',
          lexicon: '$tts/lexicon.txt',
          tokens: '$tts/tokens.txt',
        ),
      ),
    ));
  });

  Future<String> listen(List<Float32List> audio) async {
    final engine = OnDeviceSpeechEngine(_DirStore(asr!), audioSource: mic(audio), libraryPath: lib);
    final listener = ContinuousListener(engine);
    final u = await listener.listenTurn(localeId: 'en_IN').timeout(const Duration(seconds: 60));
    await engine.dispose();
    return u?.text ?? '';
  }

  test('a 3.5 s pause after "and" does not end the turn', () async {
    final text = await listen([
      silence(0.5),
      say('Open the assets page and'),
      silence(3.5), // thinking
      say('search for bay gore plot four.'),
    ]);
    // ignore: avoid_print
    print('heard: $text');
    expect(text, contains('search'));
    final intent = IntentParser().parse(text);
    expect(intent.type, IntentType.search);
    expect(intent['query'], contains('plot 4'));
  }, skip: skip, timeout: const Timeout(Duration(minutes: 2)));

  test('form details with a hesitation pause arrive as one turn', () async {
    final text = await listen([
      silence(0.5),
      say('Farmer name Ramesh, mobile number'),
      silence(3.0), // looking for the number
      say('nine eight four five zero one two three four five.'),
    ]);
    // ignore: avoid_print
    print('heard: $text');
    expect(text, matches(RegExp(r'ra.?.?m'))); // synthetic voice: "ramesh" / "ramish" / "raymish"
    // The recogniser writes numbers as words; the app normalises them.
    final normalized = TextNormalizer.normalize(text);
    expect(normalized.replaceAll(RegExp(r'\D'), ''), contains('98450'));
  }, skip: skip, timeout: const Timeout(Duration(minutes: 2)));

  test('a real pause after a complete sentence does end the turn', () async {
    final audio = say('How many farmers do I have?');
    final speech = Duration(milliseconds: audio.length ~/ 16);
    final sw = Stopwatch()..start();
    final text = await listen([silence(0.5), audio]);
    // ignore: avoid_print
    print('heard: $text in ${sw.elapsed.inMilliseconds} ms');
    expect(IntentParser().parse(text).type, IntentType.countQuery);
    // Played in real time: 0.5 s lead-in + the speech + the 2.2 s base
    // silence allowance, plus model load. Well under the 4-8 s used when
    // the speaker trails off mid-sentence.
    expect(sw.elapsed - speech, lessThan(const Duration(milliseconds: 8500)));
  }, skip: skip, timeout: const Timeout(Duration(minutes: 2)));
}
