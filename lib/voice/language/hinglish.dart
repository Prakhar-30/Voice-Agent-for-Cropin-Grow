import 'language_pack.dart';

/// Hinglish: Hindi spoken with English words, as most field staff talk
/// ("naya farmer add karo", "begur plot 4 ki crop health batao").
///
/// The English recogniser already writes it in Latin script, so this small
/// table ships inside the app (no pack download needed). The Hindi pack
/// merges the same table, so it also works after switching to Hindi.
class Hinglish {
  Hinglish._();

  /// Romanised Hindi (with common spellings) -> English token for the NLU.
  /// An empty value drops the word (helpers such as "karo", "hai", "ka").
  static const lexicon = <String, String>{
    // ---- command verbs
    'khol do': 'open', 'kholo': 'open', 'kholiye': 'open', 'kholna': 'open', 'kholen': 'open', 'open karo': 'open',
    'dikha do': 'open', 'dikhao': 'open', 'dikhaiye': 'open', 'dikhana': 'open', 'dikhaao': 'open',
    'pe jao': 'open', 'par jao': 'open', 'mein jao': 'open', 'chalo': 'open',
    'dhundo': 'search', 'dhoondo': 'search', 'dhundho': 'search', 'dhoondho': 'search', 'khojo': 'search', 'search karo': 'search',
    'jodo': 'add', 'jod do': 'add', 'joden': 'add', 'add karo': 'add', 'add kar do': 'add',
    'bata do': 'tell me', 'batao': 'tell me', 'btao': 'tell me', 'bataiye': 'tell me', 'bataao': 'tell me',
    'bhar do': 'fill', 'bharo': 'fill', 'fill karo': 'fill',
    'save karo': 'submit', 'submit karo': 'submit', 'jama karo': 'submit', 'jama kar do': 'submit', 'save kar do': 'submit', 'submit kar do': 'submit',
    'hata do': 'clear', 'hatao': 'clear', 'mita do': 'clear', 'clear karo': 'clear',
    'badal do': 'change', 'badlo': 'change', 'change karo': 'change', 'sahi karo': 'correct', 'theek karo': 'correct',
    'raise karo': 'raise', 'darj karo': 'raise', 'darj kar do': 'raise',
    'band karo': 'cancel', 'rehne do': 'cancel', 'chhodo': 'cancel', 'cancel karo': 'cancel',
    'wapas jao': 'back', 'peeche jao': 'back', 'wapas': 'back',
    'sort karo': 'sort', 'filter karo': 'filter', 'photo lo': 'take photos', 'photo khicho': 'take photos',
    // ---- question words
    'kitne': 'how many', 'kitni': 'how many', 'kitna': 'how many',
    'kya hai': 'what is', 'kya': 'what', 'kaisi hai': 'how is', 'kaisa hai': 'how is', 'kaise': 'how',
    'kab': 'when', 'kahan': 'where', 'kaun': 'who', 'kon': 'who',
    // ---- nouns
    'kisano': 'farmers', 'kisanon': 'farmers', 'kisaan': 'farmer', 'kisan': 'farmer', 'kissan': 'farmer',
    'khet': 'plot', 'kheth': 'plot', 'kheton': 'plots',
    'naam': 'name', 'gaon': 'village', 'gaanv': 'village', 'gav': 'village', 'zila': 'district', 'jila': 'district',
    'rajya': 'state', 'pata': 'address', 'pita ka naam': 'father name',
    'fasal ki sehat': 'crop health', 'fasal ki halat': 'crop health', 'fasal ka haal': 'crop health', 'fasal': 'crop', 'fasl': 'crop',
    'mausam': 'weather', 'paidavar': 'yield', 'paidawar': 'yield', 'upaj': 'yield', 'salah': 'advisory',
    'mitti': 'soil', 'sinchai': 'irrigation', 'nahar': 'canal',
    'fasal nuksan': 'harvest loss', 'nuksan': 'loss', 'nuksaan': 'loss', 'nukasan': 'loss',
    'pratishat': 'percent', 'ekad': 'acres', 'ekar': 'acres',
    'tippani': 'comments', 'kaam': 'tasks', 'jankari': 'details', 'jaankari': 'details',
    'bimari': 'disease', 'beemari': 'disease', 'rog': 'disease', 'keede': 'pest', 'keet': 'pest',
    'buwai ki tarikh': 'sowing date', 'buwai': 'sowing', 'buai': 'sowing', 'tarikh': 'date', 'taarikh': 'date',
    'malik': 'owner', 'aaj': 'today', 'purush': 'male', 'aadmi': 'male', 'mahila': 'female', 'aurat': 'female',
    // ---- small words
    'naya': 'new', 'nayi': 'new', 'naye': 'new', 'sab': 'all', 'sabhi': 'all', 'saare': 'all',
    'pehla': 'first', 'pahla': 'first', 'pehle wala': 'first', 'doosra': 'second', 'dusra': 'second', 'teesra': 'third', 'tisra': 'third',
    'aakhri': 'last', 'akhri': 'last',
    'haan ji': 'yes', 'haanji': 'yes', 'haan': 'yes', 'ji haan': 'yes', 'bilkul': 'yes', 'theek hai': 'yes', 'thik hai': 'yes',
    'nahin': 'no', 'nahi': 'no', 'mat karo': 'no',
    'ek': 'one', 'teen': 'three', 'chaar': 'four', 'char': 'four', 'paanch': 'five', 'panch': 'five', 'chhe': 'six',
    'saat': 'seven', 'aath': 'eight', 'nau': 'nine', 'das': 'ten', 'sau': 'hundred',
    'aur': 'and', 'phir': 'then', 'fir': 'then', 'mein': 'in', 'se': 'from',
    'mera': 'my', 'meri': 'my', 'mere': 'my', 'mujhe': '', 'humein': '', 'zara': '', 'jara': '',
    'kar do': '', 'kar dijiye': '', 'kijiye': '', 'karo': '', 'karein': '', 'kariye': '', 'karna': '',
    'wala': '', 'wali': '', 'waale': '', 'vala': '', 'hai': '', 'hain': '', 'ka': '', 'ki': '', 'ke': '',
    'ko': '', 'bhi': '', 'na': '', 'ji': '', 'chahiye': '',
  };

  /// Words that only a Hinglish sentence contains; one is enough.
  static const _strong = {
    'karo', 'kholo', 'dikhao', 'batao', 'btao', 'jodo', 'dhundo', 'dhoondo', 'bharo', 'hatao', 'badlo',
    'kitne', 'kitni', 'kisan', 'kisaan', 'naya', 'nayi', 'bataiye', 'kholiye', 'dikhaiye', 'chahiye', 'mujhe',
  };

  /// Weaker hints; two are needed ("ka", "hai" also appear in names).
  static const _weak = {'kya', 'hai', 'ka', 'ki', 'ke', 'mein', 'aur', 'naam', 'khet', 'mera', 'wala', 'fasal', 'haan', 'nahi', 'gaon'};

  /// Phrase hints for the recogniser so it writes these words, not
  /// English look-alikes ("kholo", not "colo").
  static const hints = ['kholo', 'dikhao', 'batao', 'karo', 'jodo', 'dhundo', 'kisan', 'naya', 'kitne', 'fasal', 'khet', 'naam', 'gaon'];

  static final _sorted = lexicon.keys.toList()..sort((a, b) => b.length.compareTo(a.length));

  static bool detect(String text) {
    final words = text.toLowerCase().split(RegExp(r'[^a-z]+')).where((w) => w.isNotEmpty).toList();
    if (words.any(_strong.contains)) return true;
    return words.where(_weak.contains).toSet().length >= 2;
  }

  static String toEnglish(String text) => LanguagePack.reorderVerbs(apply(text, lexicon, _sorted));

  /// Replaces whole words/phrases from [lex] (keys ordered longest first).
  static String apply(String text, Map<String, String> lex, List<String> keysLongestFirst) {
    var t = ' ${text.toLowerCase()} ';
    for (final k in keysLongestFirst) {
      t = t.replaceAllMapped(RegExp('(?<=[\\s,.?!])${RegExp.escape(k)}(?=[\\s,.?!])'), (_) => lex[k]!);
    }
    return t.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r' (?=[,.?!])'), '').trim();
  }
}
