/// Google's Hindi recogniser writes the English words people mix in using
/// Hindi script ("फार्मर नेम इज़ गोपाल कुमार, हिज़ मोबाइल नंबर इज़ …"), and
/// people's and places' names in Hindi script too.
///
/// [lexicon] maps those English words back so labels like "farmer name" and
/// "his mobile number is" are found; [romanise] writes whatever is left
/// (names, villages) in Latin letters, so it matches the app's records and
/// fills the form as "Gopal Kumar".
class Devanagari {
  Devanagari._();

  static const lexicon = <String, String>{
    // labels and fillers
    'नेम': 'name', 'नेम्स': 'names', 'इज': 'is', 'इज़': 'is', 'हिज': 'his', 'हिज़': 'his', 'हर': 'her',
    'द': 'the', 'ऑफ': 'of', 'ऑफ़': 'of', 'एंड': 'and', 'ऐंड': 'and', 'इन': 'in', 'ऑन': 'on', 'फॉर': 'for', 'फ़ॉर': 'for',
    'उसका': 'his', 'उसकी': 'her', 'इनका': 'his', 'इनकी': 'her', 'उनका': 'his', 'उनकी': 'her',
    'फार्मर': 'farmer', 'फ़ार्मर': 'farmer', 'फार्मर्स': 'farmers', 'फ़ार्मर्स': 'farmers', 'फॉर्मर': 'farmer',
    'मोबाइल': 'mobile', 'मोबाईल': 'mobile', 'फोन': 'phone', 'फ़ोन': 'phone', 'नंबर': 'number', 'नम्बर': 'number',
    'एज': 'age', 'उम्र': 'age', 'उमर': 'age', 'ईयर': 'years', 'ईयर्स': 'years', 'इयर्स': 'years', 'ओल्ड': 'old', 'साल': 'years',
    'एड्रेस': 'address', 'ऐड्रेस': 'address', 'पता': 'address', 'विलेज': 'village', 'गांव': 'village', 'गाँव': 'village',
    'डिस्ट्रिक्ट': 'district', 'जिला': 'district', 'ज़िला': 'district', 'स्टेट': 'state', 'राज्य': 'state',
    'प्रोजेक्ट': 'project', 'फादर': 'father', 'फ़ादर': 'father', 'पिता': 'father',
    'डेट': 'date', 'बर्थ': 'birth', 'जेंडर': 'gender', 'मेल': 'male', 'फीमेल': 'female', 'फ़ीमेल': 'female',
    'एरिया': 'area', 'एकड़': 'acres', 'एकर': 'acres', 'हेक्टेयर': 'hectares', 'सॉइल': 'soil', 'क्रॉप': 'crop',
    // objects
    'एसेट': 'asset', 'ऐसेट': 'asset', 'एसेट्स': 'assets', 'ऐसेट्स': 'assets', 'प्लॉट': 'plot', 'प्लाट': 'plot',
    'फील्ड': 'field', 'फ़ील्ड': 'field', 'फार्म': 'farm', 'फ़ार्म': 'farm', 'अलर्ट': 'alert', 'अलर्ट्स': 'alerts',
    'टास्क': 'task', 'टास्क्स': 'tasks', 'टास्कस': 'tasks', 'शेड्यूल्ड': 'scheduled', 'अनशेड्यूल्ड': 'unscheduled',
    'टुडे': 'today', 'टुमारो': 'tomorrow', 'ऑल': 'all',
    // verbs
    'ऐड': 'add', 'एड': 'add', 'ऐड करना है': 'add', 'एड करना है': 'add', 'रेज': 'raise', 'रेज़': 'raise', 'रेस': 'raise',
    'सेव': 'save', 'सबमिट': 'submit', 'ओपन': 'open', 'सर्च': 'search', 'नेक्स्ट': 'next', 'स्किप': 'skip',
    'लेट्स': "let's", 'करना है': '', 'करना': '', 'करो': '', 'कर दो': '', 'है': '', 'हैं': '',
  };

  static const _consonants = {
    'क': 'k', 'ख': 'kh', 'ग': 'g', 'घ': 'gh', 'ङ': 'n', 'च': 'ch', 'छ': 'chh', 'ज': 'j', 'झ': 'jh', 'ञ': 'n',
    'ट': 't', 'ठ': 'th', 'ड': 'd', 'ढ': 'dh', 'ण': 'n', 'त': 't', 'थ': 'th', 'द': 'd', 'ध': 'dh', 'न': 'n',
    'प': 'p', 'फ': 'ph', 'ब': 'b', 'भ': 'bh', 'म': 'm', 'य': 'y', 'र': 'r', 'ल': 'l', 'व': 'v',
    'श': 'sh', 'ष': 'sh', 'स': 's', 'ह': 'h', 'ळ': 'l',
    'क़': 'q', 'ख़': 'kh', 'ग़': 'g', 'ज़': 'z', 'ड़': 'r', 'ढ़': 'rh', 'फ़': 'f', 'य़': 'y',
  };
  static const _nukta = {'क': 'q', 'ख': 'kh', 'ग': 'g', 'ज': 'z', 'ड': 'r', 'ढ': 'rh', 'फ': 'f', 'य': 'y'};
  static const _vowels = {
    'अ': 'a', 'आ': 'a', 'इ': 'i', 'ई': 'i', 'उ': 'u', 'ऊ': 'u', 'ए': 'e', 'ऐ': 'ai', 'ओ': 'o', 'औ': 'au',
    'ऋ': 'ri', 'ऑ': 'o', 'ऍ': 'e',
  };
  static const _matras = {
    'ा': 'a', 'ि': 'i', 'ी': 'i', 'ु': 'u', 'ू': 'u', 'ृ': 'ri', 'े': 'e', 'ै': 'ai', 'ो': 'o', 'ौ': 'au',
    'ॉ': 'o', 'ॅ': 'e',
  };
  static const _virama = '्';
  static const _nuktaSign = '़';

  static final _word = RegExp(r'[ऀ-ॿ]+');

  /// "गोपाल कुमार" -> "gopal kumar", "प्रकाश श्रीवास्तव" -> "prakash shrivastav".
  static String romanise(String text) => text.replaceAllMapped(_word, (m) => _word1(m.group(0)!));

  static String _word1(String w) {
    final out = StringBuffer();
    final chars = w.split('');
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (_consonants.containsKey(c)) {
        var latin = _consonants[c]!;
        if (i + 1 < chars.length && chars[i + 1] == _nuktaSign) {
          latin = _nukta[c] ?? latin;
          i++;
        }
        out.write(latin);
        final next = i + 1 < chars.length ? chars[i + 1] : null;
        if (next == _virama) {
          i++;
        } else if (next != null && _matras.containsKey(next)) {
          out.write(_matras[next]);
          i++;
        } else if (next != null) {
          out.write('a'); // inherent vowel; dropped at the end of a word
        }
      } else if (_vowels.containsKey(c)) {
        out.write(_vowels[c]);
      } else if (c == 'ं' || c == 'ँ') {
        out.write('n');
      } else if (c == 'ः') {
        out.write('h');
      } else if (_matras.containsKey(c)) {
        out.write(_matras[c]);
      } else if (RegExp(r'[०-९]').hasMatch(c)) {
        out.write(c.codeUnitAt(0) - 0x0966);
      }
      // anything else (danda, nukta on its own) is dropped
    }
    return out.toString();
  }
}
