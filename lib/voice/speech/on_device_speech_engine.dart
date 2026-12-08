import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'asr_model_store.dart';
import 'asr_models.dart';
import 'speech_engine.dart';
import 'streaming_decoder.dart';

/// Offline recogniser: microphone PCM -> sherpa-onnx streaming model.
///
/// Unlike the platform recogniser it never stops on silence; it runs until
/// [stop]. Turn ends are decided by [TurnEndpointer], so pauses and
/// "umm…" never cut the speaker off. Works with no network.
class OnDeviceSpeechEngine implements SpeechEngine {
  OnDeviceSpeechEngine(this.store, {AudioRecorder? recorder, this.audioSource, this.libraryPath})
      : _recorder = audioSource == null ? (recorder ?? AudioRecorder()) : null;

  final AsrModelStore store;

  /// 16 kHz mono PCM16 in place of the microphone (tests, replayed audio).
  final Future<Stream<Uint8List>> Function()? audioSource;

  /// Native library folder, only for desktop test hosts.
  final String? libraryPath;
  final AudioRecorder? _recorder;
  final _ctrl = StreamController<SpeechEvent>.broadcast();
  StreamingDecoder? _decoder;
  String? _loaded;
  StreamSubscription<List<int>>? _mic;
  bool _listening = false;

  static String languageOf(String localeId) => localeId.split(RegExp('[_-]')).first;

  @override
  Stream<SpeechEvent> get events => _ctrl.stream;

  @override
  bool get isListening => _listening;

  @override
  Future<bool> initialize() async => _recorder == null || await _recorder.hasPermission();

  /// True when a model for [localeId] is downloaded.
  Future<bool> supports(String localeId) async {
    final spec = AsrModels.forLanguage(languageOf(localeId));
    return spec != null && await store.isInstalled(spec);
  }

  @override
  Future<List<String>> availableLocales() async => [
        for (final m in AsrModels.all)
          if (await store.isInstalled(m)) m.languageCode,
      ];

  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    final spec = AsrModels.forLanguage(languageOf(localeId));
    if (spec == null || !await store.isInstalled(spec)) {
      _ctrl.add(const EngineStopped('no on-device model', isError: true, permanent: true));
      return;
    }
    if (!await initialize()) {
      _ctrl.add(const EngineStopped('error_permission', isError: true, permanent: true));
      return;
    }
    if (_loaded != spec.name) {
      _decoder?.dispose();
      _decoder = await StreamingDecoder.load(spec, await store.dirFor(spec), libraryPath: libraryPath);
      _loaded = spec.name;
    } else {
      _decoder!.reset();
    }
    final audio = audioSource != null
        ? await audioSource!()
        : await _recorder!.startStream(const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: StreamingDecoder.sampleRate,
            numChannels: 1,
            autoGain: true,
            noiseSuppress: true,
            echoCancel: true,
          ));
    _listening = true;
    _mic = audio.listen((bytes) {
      final samples = StreamingDecoder.pcm16ToFloat(bytes);
      _ctrl.add(SoundLevel(StreamingDecoder.level(samples)));
      final text = _decoder!.accept(samples);
      if (text != null) _ctrl.add(PartialResult(text));
    }, onError: (Object e) {
      _ctrl.add(EngineStopped('$e', isError: true));
    });
  }

  @override
  Future<void> stop() async {
    if (!_listening) return;
    await _halt();
    final text = _decoder?.finish() ?? '';
    if (text.isNotEmpty) _ctrl.add(FinalResult(text, -1));
  }

  @override
  Future<void> cancel() => _halt();

  Future<void> _halt() async {
    _listening = false;
    await _mic?.cancel();
    _mic = null;
    final rec = _recorder;
    if (rec != null && await rec.isRecording()) await rec.stop();
  }

  Future<void> dispose() async {
    await _halt();
    _decoder?.dispose();
    await _recorder?.dispose();
  }
}

/// Uses the on-device model when one is installed for the language, and the
/// platform recogniser otherwise (or if the model fails to start).
class HybridSpeechEngine implements SpeechEngine {
  HybridSpeechEngine({required this.onDevice, required this.platform}) {
    onDevice.events.listen(_forward(onDevice));
    platform.events.listen(_forward(platform));
  }

  final OnDeviceSpeechEngine onDevice;
  final SpeechEngine platform;
  final _ctrl = StreamController<SpeechEvent>.broadcast();
  SpeechEngine? _active;

  /// Which engine the current/last session used ("on-device" / "platform").
  String get mode => identical(_active, onDevice) ? 'on-device' : 'platform';

  void Function(SpeechEvent) _forward(SpeechEngine from) => (e) {
        if (!identical(from, _active)) return;
        // A failed on-device start falls back to the platform recogniser.
        if (identical(from, onDevice) && e is EngineStopped && e.permanent && e.reason == 'no on-device model') {
          return;
        }
        _ctrl.add(e);
      };

  @override
  Stream<SpeechEvent> get events => _ctrl.stream;

  @override
  bool get isListening => _active?.isListening ?? false;

  @override
  Future<bool> initialize() async => await platform.initialize() || await onDevice.initialize();

  @override
  Future<List<String>> availableLocales() async => {...await platform.availableLocales(), ...await onDevice.availableLocales()}.toList();

  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    _active = await onDevice.supports(localeId) ? onDevice : platform;
    try {
      await _active!.start(localeId: localeId, phrases: phrases);
    } catch (_) {
      if (!identical(_active, onDevice)) rethrow;
      _active = platform;
      await platform.start(localeId: localeId, phrases: phrases);
    }
  }

  @override
  Future<void> stop() async => _active?.stop();

  @override
  Future<void> cancel() async => _active?.cancel();
}
