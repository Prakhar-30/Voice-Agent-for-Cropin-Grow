import 'dart:io';

import 'package:cropin_grow_voice/voice/language/language_pack_manager.dart';
import 'package:cropin_grow_voice/voice/language/languages.dart';
import 'package:cropin_grow_voice/voice/speech/asr_model_store.dart';
import 'package:cropin_grow_voice/voice/speech/asr_models.dart';
import 'package:cropin_grow_voice/voice/speech/on_device_speech_engine.dart';
import 'package:cropin_grow_voice/voice/speech/speech_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class FileDownloader implements PackDownloader {
  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) async {
    onProgress(1);
    return File('language_packs/${lang.code}.json').readAsStringSync();
  }
}

/// Model store that "installs" instantly, or fails on demand.
class FakeStore extends AsrModelStore {
  FakeStore({this.fail = false}) : super(() async => Directory.systemTemp);
  final bool fail;
  final installed = <String>{};

  @override
  Future<bool> isInstalled(AsrModelSpec spec) async => installed.contains(spec.languageCode);

  @override
  Future<String> install(AsrModelSpec spec, {void Function(double)? onProgress, HttpClient? client}) async {
    onProgress?.call(0.5);
    if (fail) throw const SocketException('offline');
    installed.add(spec.languageCode);
    onProgress?.call(1);
    return '/models/${spec.name}';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('model catalogue: real sherpa-onnx streaming models only where they exist', () {
    expect(AsrModels.all.map((m) => m.languageCode), ['en', 'es', 'fr', 'de', 'bn']);
    expect(AsrModels.forLanguage('hi'), isNull);
    expect(AsrModels.forLanguage('en')!.url,
        'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-streaming-zipformer-en-kroko-2025-08-06.tar.bz2');
    expect(Languages.byCode('fr').packSizeMb.round(), 55);
    expect(Languages.byCode('ta').packSizeMb, lessThan(1));
    expect(Languages.byCode('ta').hasOfflineSpeech, isFalse);
  });

  test('a pack download brings the speech model when one exists', () async {
    final store = FakeStore();
    final mgr = LanguagePackManager(downloader: FileDownloader(), speechModels: store);
    final seen = <double>[];
    mgr.addListener(() => seen.add(mgr.progress(Languages.byCode('fr'))));
    expect(await mgr.download(Languages.byCode('fr')), isTrue);
    expect(mgr.hasOfflineSpeech(Languages.byCode('fr')), isTrue);
    expect(seen.where((p) => p > 0.05 && p < 1), isNotEmpty, reason: 'model share of the progress bar');

    // Tamil has no streaming model: pack only, the phone recogniser is used.
    expect(await mgr.download(Languages.byCode('ta')), isTrue);
    expect(mgr.hasOfflineSpeech(Languages.byCode('ta')), isFalse);
  });

  test('a failed model download still leaves a working pack', () async {
    final mgr = LanguagePackManager(downloader: FileDownloader(), speechModels: FakeStore(fail: true));
    expect(await mgr.download(Languages.byCode('de')), isTrue);
    expect(mgr.isInstalled(Languages.byCode('de')), isTrue);
    expect(mgr.hasOfflineSpeech(Languages.byCode('de')), isFalse);
  });

  test('English offline speech is an optional extra download', () async {
    final store = FakeStore();
    final mgr = LanguagePackManager(downloader: FileDownloader(), speechModels: store);
    expect(mgr.hasOfflineSpeech(Languages.english), isFalse);
    expect(await mgr.downloadOfflineSpeech(Languages.english), isTrue);
    expect(mgr.hasOfflineSpeech(Languages.english), isTrue);
    // After an app restart the installed model is found again.
    final again = LanguagePackManager(downloader: FileDownloader(), speechModels: store);
    await again.refreshOfflineSpeech();
    expect(again.hasOfflineSpeech(Languages.english), isTrue);
  });

  test('hybrid engine uses the phone recogniser when no model is installed', () async {
    final platform = ManualSpeechEngine();
    final hybrid = HybridSpeechEngine(onDevice: OnDeviceSpeechEngine(FakeStore()), platform: platform);
    final got = <SpeechEvent>[];
    hybrid.events.listen(got.add);
    await hybrid.start(localeId: 'hi_IN');
    expect(hybrid.mode, 'platform');
    expect(platform.isListening, isTrue);
    platform.emitPartial('किसान जोड़ो');
    await Future<void>.delayed(Duration.zero);
    expect(got.whereType<PartialResult>().single.text, 'किसान जोड़ो');
  });
}
