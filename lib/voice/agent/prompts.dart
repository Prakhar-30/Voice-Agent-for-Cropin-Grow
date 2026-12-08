import '../language/language_pack.dart';

/// Every line the assistant says, in one place.
///
/// Writing rules (from VUI research - see docs/VOICE_UX_RESEARCH.md):
///  * one breath per turn; lead with the outcome ("Filled 4 fields")
///  * at most 3 examples / options read aloud, the rest go on screen
///  * confirm implicitly for reads, explicitly before anything is saved
///  * every error offers a way forward - never a dead end
///  * name the screen the user is on so they always know where they are
class Prompts {
  Prompts([this.pack]);
  final LanguagePack? pack;

  static const english = <String, String>{
    'greeting_first':
        "Hi, I'm your Grow assistant. I can find farmers and plots, fill forms for you, raise alerts and answer questions about your farms. Go ahead, I'm listening.",
    'greeting_return': "How can I help? I'm listening.",
    'listening': 'Listening…',
    'thinking': 'Working on it…',
    'not_understood': "Sorry, I didn't catch that.",
    'opening': 'Opening {screen}.',
    'cancelled': 'Okay, cancelled.',
    'done': 'Done.',
    'form_intro': "Tell me the {form} details in any order. I'll fill them in and tell you what's left.",
    'filled': 'Filled {list}.',
    'check': 'Please check {field}: I heard {value}.',
    'left': 'Still left: {list}.',
    'all_done': "All required details are filled. Say submit when you're ready.",
    'confirm_submit': 'Shall I submit?',
    'submitted': 'Saved successfully.',
    'photos': 'Photos have to be taken on screen. Tap Take Photos.',
    'pack_offer': "It sounds like you're speaking {language}. Download the {language} pack to continue?",
    'pack_ready': '{language} is ready. Go ahead, I’m listening.',
    'lang_trouble': "I'm having trouble understanding. Would you like to pick another language?",
    'found_n': 'I found {n} matches.',
    'no_match': "I couldn't find {query}.",
  };

  String t(String key, [Map<String, Object> params = const {}]) {
    var s = pack?.prompts[key] ?? english[key] ?? key;
    params.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }

  String label(String fieldKey, String fallback) => pack?.labels[fieldKey] ?? fallback;

  /// Time-aware greeting for the first open of the day.
  static String salutation(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning!';
    if (h < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  /// Max three spoken examples per screen; shown as tappable chips too.
  static List<String> examplesFor(String route) => switch (route) {
        'home' => ['Show crop health of begur plot 4', 'How many farmers do I have?', 'Open assets and search begur plot 4'],
        'farmers' => ['Add a new farmer', 'Find farmer Gopal Kumar', 'How many farmers?'],
        'assets' => ['Sort by area, max to min', 'Show only broccoli', 'Open begur plot 4'],
        'tasks' => ['Fill task for begur plot 3 and Cropin plot-1', 'Select all', 'Next'],
        'reports' => ['Open Boletín meteorológico', 'Open weather and climate', 'Open Alertas'],
        'add_farmer' => ['Name Ramesh Gowda, mobile 98450 12345', 'Project Gopal Farm Broccoli, village Begur', "What's left?"],
        'add_asset' => ['Owned by Gopal Kumar, 10 acres, sandy loam', 'Irrigation bore well, project Gopal Task Demo', 'Use current location'],
        'asset_details' => ['Raise an alert', "What's the crop health?", 'Any alerts on this plot?'],
        'alerts' => ['Raise alert', 'Go back'],
        'select_alert_type' => ['NO FA', 'Test Alert new', 'brocli_alert'],
        'raise_alert' => ['Affected area 2 acres, harvest loss 10 percent', 'Comment leaves turning yellow', 'Save'],
        'fill_task' => ['Select begur plot 3 and Cropin plot-1', 'Select all', 'Next'],
        'asset_filter' => ['Gopal farm broccoli', 'Durum wheat', 'Clear all'],
        _ => ['Open assets', 'Add a new farmer', 'Raise an alert'],
      };

  /// Natural list: "a, b and c".
  static String join(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
  }

  static String screenName(String route) => switch (route) {
        'home' => 'Home',
        'farmers' => 'Farmers',
        'assets' => 'Assets',
        'tasks' => 'Tasks',
        'reports' => 'Reports',
        'add_farmer' => 'Add Farmer',
        'add_asset' => 'Add Asset',
        'alerts' => 'Alerts',
        'fill_task' => 'Fill Task',
        'asset_filter' => 'Asset Filter',
        'raise_alert' => 'Raise alert',
        'select_alert_type' => 'Select alert type',
        'notifications' => 'Notifications',
        _ => route,
      };

  /// Speaks a digit string digit-by-digit in groups so TTS doesn't say
  /// "nine billion eight hundred...".
  static String speakDigits(String v) {
    if (!RegExp(r'^\d{5,}$').hasMatch(v)) return v;
    final g = <String>[];
    for (var i = 0; i < v.length; i += v.length == 10 && i == 0 ? 5 : 5) {
      g.add(v.substring(i, (i + 5).clamp(0, v.length)).split('').join(' '));
    }
    return g.join(', ');
  }
}
