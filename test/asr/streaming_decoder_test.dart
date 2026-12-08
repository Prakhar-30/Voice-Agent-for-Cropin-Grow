// Runs the real on-device model when ASR_TEST_MODEL_DIR points at an
// extracted sherpa-onnx model folder (skipped otherwise):
//   ASR_TEST_MODEL_DIR=/path/sherpa-onnx-streaming-zipformer-en-kroko-2025-08-06 flutter test test/asr
import 'dart:io';
import 'dart:typed_data';

import 'package:cropin_grow_voice/voice/speech/asr_models.dart';
import 'package:cropin_grow_voice/voice/speech/streaming_decoder.dart';
import 'package:flutter_test/flutter_test.dart';

/// 16-bit PCM mono WAV -> samples.
Float32List readWav(String path) {
  final b = File(path).readAsBytesSync();
  final d = ByteData.sublistView(b);
  var i = 12;
  while (i + 8 <= b.length) {
    final id = String.fromCharCodes(b.sublist(i, i + 4));
    final size = d.getUint32(i + 4, Endian.little);
    if (id == 'data') return StreamingDecoder.pcm16ToFloat(Uint8List.sublistView(b, i + 8, i + 8 + size));
    i += 8 + size;
  }
  throw StateError('no data chunk');
}

void main() {
  final dir = Platform.environment['ASR_TEST_MODEL_DIR'];
  final skip = dir == null ? 'set ASR_TEST_MODEL_DIR to run' : null;
  // Folder holding libsherpa-onnx-c-api.so for this host (sherpa_onnx_linux/linux/x64).
  final lib = Platform.environment['SHERPA_ONNX_LIB_DIR'];
  Future<StreamingDecoder> load() => StreamingDecoder.load(AsrModels.forLanguage('en')!, dir!,
      libraryPath: lib);

  test('decodes a recording in 100 ms chunks, partials growing', () async {
    final dec = await load();
    final audio = readWav('$dir/test_wavs/0.wav');
    final partials = <String>[];
    for (var i = 0; i < audio.length; i += 1600) {
      final t = dec.accept(Float32List.sublistView(audio, i, (i + 1600).clamp(0, audio.length)));
      if (t != null) partials.add(t);
    }
    final text = dec.finish();
    // ignore: avoid_print
    print('partials: ${partials.length}\nfinal: $text');
    expect(partials.length, greaterThan(3));
    expect(text.split(' ').length, greaterThan(5));
    dec.dispose();
  }, skip: skip);

  test('a long pause mid-sentence does not end the session', () async {
    final dec = await load();
    final audio = readWav('$dir/test_wavs/0.wav');
    final half = audio.length ~/ 2;
    for (var i = 0; i < half; i += 1600) {
      dec.accept(Float32List.sublistView(audio, i, (i + 1600).clamp(0, half)));
    }
    final before = dec.text;
    // 6 seconds of silence, as if the speaker stopped to read a document.
    for (var i = 0; i < 60; i++) {
      dec.accept(Float32List(1600));
    }
    for (var i = half; i < audio.length; i += 1600) {
      dec.accept(Float32List.sublistView(audio, i, (i + 1600).clamp(0, audio.length)));
    }
    final after = dec.finish();
    // ignore: avoid_print
    print('before pause: $before\nafter: $after');
    expect(after.startsWith(before.split(' ').take(3).join(' ')), isTrue);
    expect(after.split(' ').length, greaterThan(before.split(' ').length));
    dec.dispose();
  }, skip: skip);
}
