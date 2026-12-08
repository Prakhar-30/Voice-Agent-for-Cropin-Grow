import '../speech/asr_models.dart';

enum LanguageRegion { bundled, indian, international }

/// A language the assistant can speak. Only English ships inside the APK;
/// everything else is an on-demand pack so the app stays light.
class LanguageInfo {
  const LanguageInfo({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.localeId,
    required this.region,
    this.script,
  });

  final String code; // ISO-639-1
  final String name;
  final String nativeName;
  final String localeId; // speech_to_text / TTS locale
  final LanguageRegion region;

  /// Download size shown in the picker: the on-device speech model where
  /// one exists, otherwise just the word lists and prompts (< 1 MB).
  double get packSizeMb => (AsrModels.forLanguage(code)?.sizeMb ?? 0) + 0.1;

  /// Whether an offline (on-device) speech model exists for the language.
  bool get hasOfflineSpeech => AsrModels.forLanguage(code) != null;

  /// Unicode block that identifies the language in a transcript.
  final RegExp? script;

  bool get bundled => region == LanguageRegion.bundled;
}

class Languages {
  Languages._();

  static final english = LanguageInfo(
      code: 'en', name: 'English', nativeName: 'English', localeId: 'en_IN',
      region: LanguageRegion.bundled);

  static final all = <LanguageInfo>[
    english,
    // Indian - Hindi, Punjabi, Bengali, Gujarati + the four major southern languages
    LanguageInfo(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', localeId: 'hi_IN', region: LanguageRegion.indian, script: RegExp(r'[ऀ-ॿ]')),
    LanguageInfo(code: 'ta', name: 'Tamil', nativeName: 'தமிழ்', localeId: 'ta_IN', region: LanguageRegion.indian, script: RegExp(r'[஀-௿]')),
    LanguageInfo(code: 'te', name: 'Telugu', nativeName: 'తెలుగు', localeId: 'te_IN', region: LanguageRegion.indian, script: RegExp(r'[ఀ-౿]')),
    LanguageInfo(code: 'kn', name: 'Kannada', nativeName: 'ಕನ್ನಡ', localeId: 'kn_IN', region: LanguageRegion.indian, script: RegExp(r'[ಀ-೿]')),
    LanguageInfo(code: 'ml', name: 'Malayalam', nativeName: 'മലയാളം', localeId: 'ml_IN', region: LanguageRegion.indian, script: RegExp(r'[ഀ-ൿ]')),
    LanguageInfo(code: 'pa', name: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', localeId: 'pa_IN', region: LanguageRegion.indian, script: RegExp(r'[਀-੿]')),
    LanguageInfo(code: 'bn', name: 'Bengali', nativeName: 'বাংলা', localeId: 'bn_IN', region: LanguageRegion.indian, script: RegExp(r'[ঀ-৿]')),
    LanguageInfo(code: 'gu', name: 'Gujarati', nativeName: 'ગુજરાતી', localeId: 'gu_IN', region: LanguageRegion.indian, script: RegExp(r'[઀-૿]')),
    // International
    LanguageInfo(code: 'es', name: 'Spanish', nativeName: 'Español', localeId: 'es_ES', region: LanguageRegion.international),
    LanguageInfo(code: 'fr', name: 'French', nativeName: 'Français', localeId: 'fr_FR', region: LanguageRegion.international),
    LanguageInfo(code: 'de', name: 'German', nativeName: 'Deutsch', localeId: 'de_DE', region: LanguageRegion.international),
  ];

  static LanguageInfo byCode(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => english);

  /// Romanised words that give away a language even when the English
  /// recogniser transcribes it ("kisan ka naam" / "abrir agricultor").
  static const sniffWords = <String, List<String>>{
    'hi': ['kya', 'hai', 'karo', 'kholo', 'naam', 'kisan', 'khet', 'mera', 'mujhe', 'dikhao', 'jodo', 'nahi', 'kitne', 'kaise', 'aur', 'ka', 'ki', 'ke', 'batao', 'chahiye'],
    'ta': ['enna', 'illai', 'vivasayi', 'peyar', 'thirai', 'sollu', 'vendum', 'eppadi'],
    'te': ['emiti', 'ledu', 'raithu', 'peru', 'cheppu', 'kavali', 'ela', 'chupinchu'],
    'kn': ['enu', 'illa', 'raitha', 'hesaru', 'beku', 'thorisu', 'hege', 'maadi'],
    'ml': ['enthu', 'illa', 'karshakan', 'peru', 'venam', 'kaanikku', 'engane'],
    'pa': ['ki', 'nahi', 'kisaan', 'naa', 'dikhao', 'chahida', 'kiven'],
    'bn': ['ki', 'na', 'krishak', 'naam', 'dekhao', 'chai', 'kemon', 'koro'],
    'gu': ['shu', 'nathi', 'khedut', 'naam', 'batavo', 'joie', 'kevi', 'karo'],
    'es': ['abrir', 'abre', 'agricultor', 'nombre', 'quiero', 'por', 'favor', 'buscar', 'parcela', 'cuantos', 'cuántos', 'alerta', 'mostrar', 'hola'],
    'fr': ['ouvrir', 'ouvre', 'agriculteur', 'nom', 'je', 'veux', 'plait', 'chercher', 'parcelle', 'combien', 'bonjour', 'afficher'],
    'de': ['öffne', 'offne', 'landwirt', 'bauer', 'name', 'ich', 'möchte', 'bitte', 'suche', 'feld', 'wie', 'viele', 'hallo', 'zeige'],
  };

  /// Best guess of the language actually spoken, or null if it looks like
  /// English (or we cannot tell).
  static LanguageInfo? detectForeign(String transcript) {
    for (final l in all) {
      if (l.script != null && l.script!.hasMatch(transcript)) return l;
    }
    final words = transcript.toLowerCase().split(RegExp(r'[^a-zà-ÿäöüß]+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return null;
    String? best;
    var bestHits = 0;
    for (final e in sniffWords.entries) {
      final hits = words.where(e.value.contains).length;
      if (hits > bestHits) {
        bestHits = hits;
        best = e.key;
      }
    }
    // Two distinct giveaway words, or more than a third of the sentence.
    if (best != null && (bestHits >= 2 || bestHits / words.length > 0.34)) return byCode(best);
    return null;
  }
}
