/// On-device streaming speech models (sherpa-onnx), downloaded on demand.
///
/// Only languages with a published streaming model are listed. The others
/// (Hindi, Tamil, Telugu, Kannada, Malayalam, Punjabi, Gujarati) use the
/// phone's recogniser behind [ContinuousListener], which already restarts
/// it so speech is never cut off.
class AsrModelSpec {
  const AsrModelSpec({
    required this.languageCode,
    required this.name,
    required this.sizeMb,
    this.encoder = 'encoder.onnx',
    this.decoder = 'decoder.onnx',
    this.joiner = 'joiner.onnx',
    this.tokens = 'tokens.txt',
    this.modelType = 'zipformer2',
  });

  final String languageCode;

  /// Release asset name; also the folder inside the archive.
  final String name;
  final int sizeMb;
  final String encoder;
  final String decoder;
  final String joiner;
  final String tokens;
  final String modelType;

  static const _base = 'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models';

  /// Overridable mirror, e.g. Cropin's CDN: --dart-define=ASR_MODEL_BASE_URL=...
  static const _mirror = String.fromEnvironment('ASR_MODEL_BASE_URL');

  String get url => '${_mirror.isEmpty ? _base : _mirror}/$name.tar.bz2';

  List<String> get files => [encoder, decoder, joiner, tokens];
}

class AsrModels {
  AsrModels._();

  static const all = <AsrModelSpec>[
    AsrModelSpec(languageCode: 'en', name: 'sherpa-onnx-streaming-zipformer-en-kroko-2025-08-06', sizeMb: 55),
    AsrModelSpec(languageCode: 'es', name: 'sherpa-onnx-streaming-zipformer-es-kroko-2025-08-06', sizeMb: 119),
    AsrModelSpec(languageCode: 'fr', name: 'sherpa-onnx-streaming-zipformer-fr-kroko-2025-08-06', sizeMb: 55),
    AsrModelSpec(languageCode: 'de', name: 'sherpa-onnx-streaming-zipformer-de-kroko-2025-08-06', sizeMb: 55),
    AsrModelSpec(languageCode: 'bn', name: 'sherpa-onnx-streaming-zipformer-bn-vosk-2026-02-09', sizeMb: 84),
  ];

  static AsrModelSpec? forLanguage(String code) {
    for (final m in all) {
      if (m.languageCode == code) return m;
    }
    return null;
  }
}
