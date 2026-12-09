import 'dart:convert';

import 'devanagari.dart';
import 'hinglish.dart';
import 'languages.dart';

/// Contents of a downloaded language pack (`language_packs/<code>.json`).
///
///  * `lexicon` - local word/phrase -> English token the NLU understands
///                ("किसान" -> "farmer", "नाम" -> "name", "एक" -> "one").
///  * `prompts` - translations of the assistant's spoken lines (keys from
///                `prompts.dart`), with {placeholders}.
///  * `labels`  - form-field labels to read back.
///  * `asrModel`- optional on-device streaming speech model to fetch with
///                the pack (url + sha256), so recognition works offline and
///                never stops on silence.
class LanguagePack {
  LanguagePack({
    required this.info,
    required this.version,
    required this.lexicon,
    required this.prompts,
    required this.labels,
    this.asrModelUrl,
    this.verbFinal = false,
  }) : _sortedKeys = lexicon.keys.toList()..sort((a, b) => b.length.compareTo(a.length));

  final LanguageInfo info;
  final int version;
  final Map<String, String> lexicon;
  final Map<String, String> prompts;
  final Map<String, String> labels;
  final String? asrModelUrl;

  /// SOV languages (Hindi, Tamil, ...) put the verb last: "एसेट्स खोलो" ->
  /// "assets open". The command verb is moved to the front for the parser.
  final bool verbFinal;
  final List<String> _sortedKeys;

  static const _commandVerbs = [
    'take photos', 'tell me', 'open', 'search', 'add', 'submit', 'raise', 'cancel', 'help',
    'fill', 'clear', 'change', 'correct', 'sort', 'filter', 'back',
  ];

  /// Moves a clause-final command verb to the front of its clause:
  /// "assets page open and begur plot 4 search"
  ///   -> "open assets page and search begur plot 4".
  static String reorderVerbs(String text) {
    final clauses = text.split(RegExp(r' (?=(?:and|then) )'));
    return clauses.map((c) {
      final m = RegExp(r'^((?:and|then) )?(.*)$').firstMatch(c)!;
      final lead = m.group(1) ?? '';
      var body = m.group(2)!.trim();
      for (final v in _commandVerbs) {
        if (body.endsWith(' $v')) {
          body = '$v ${body.substring(0, body.length - v.length).trim()}';
          break;
        }
      }
      return '$lead$body';
    }).join(' ');
  }

  factory LanguagePack.fromJson(Map<String, dynamic> j) => LanguagePack(
        info: Languages.byCode(j['code'] as String),
        version: (j['version'] as num?)?.toInt() ?? 1,
        // Hindi speakers mix in English and romanised Hindi: the Hinglish
        // table comes along, with the pack's own entries taking priority.
        lexicon: {
          if (j['code'] == 'hi') ...Hinglish.lexicon,
          if (j['code'] == 'hi') ...Devanagari.lexicon,
          ...Map<String, String>.from(j['lexicon'] as Map? ?? {}),
        },
        prompts: Map<String, String>.from(j['prompts'] as Map? ?? {}),
        labels: Map<String, String>.from(j['labels'] as Map? ?? {}),
        asrModelUrl: (j['asrModel'] as Map?)?['url'] as String?,
        verbFinal: j['verbFinal'] == true,
      );

  factory LanguagePack.decode(String s) =>
      LanguagePack.fromJson(jsonDecode(s) as Map<String, dynamic>);

  /// Rewrites a local-language transcript into the English vocabulary the
  /// intent parser and form extractor use. Words with no entry (people,
  /// village names) pass through untouched.
  String toEnglish(String transcript) {
    var t = ' ${transcript.toLowerCase()} ';
    for (final k in _sortedKeys) {
      final key = k.toLowerCase();
      // Scripts without case and with combining marks: plain substring
      // replacement bounded by spaces / punctuation.
      t = t.replaceAllMapped(
          RegExp('(?<=[\\s,.?!])${RegExp.escape(key)}(?=[\\s,.?!])'),
          (_) => lexicon[k]!);
    }
    // Digits written in Indic scripts -> ASCII digits.
    t = t.replaceAllMapped(RegExp(r'[०-९০-৯੦-੯૦-૯௦-௯౦-౯೦-೯൦-൯]'),
        (m) => ((m.group(0)!.codeUnitAt(0) & 0xF) - 6).toString());
    // Names and places the recogniser wrote in Hindi script -> Latin, so
    // they match the app's records and fill forms as "Gopal Kumar".
    if (info.code == 'hi') t = Devanagari.romanise(t);
    t = t.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r' (?=[,.?!])'), '').trim();
    return verbFinal ? reorderVerbs(t) : t;
  }
}
