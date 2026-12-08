import 'intent.dart';
import '../speech/turn_endpointer.dart';
import 'text_normalizer.dart';

/// What the parser knows about where the user is.
class ParseContext {
  const ParseContext({
    this.route = 'home',
    this.formActive = false,
    this.awaitingYesNo = false,
    this.awaitingChoice = false,
  });
  final String route;
  final bool formActive;
  final bool awaitingYesNo;
  final bool awaitingChoice;
}

/// Offline, rule-based intent recogniser. Runs on-device with zero latency
/// and no data cost; an LLM engine can be plugged in behind the same
/// [Intent] contract for open-ended questions (see docs/ARCHITECTURE.md).
class IntentParser {
  static final _yes = RegExp(r'^(yes|yeah|yep|yup|ya|haan|han|ha|sure|ok|okay|correct|right|confirm|confirmed|go ahead|do it|please do|that is right|thats right|absolutely|of course)\b');
  static final _no = RegExp(r'^(no|nope|nah|nahi|not now|don.?t|do not|wrong|negative)\b');

  static const _screenWords = {
    'home': ['home', 'home page', 'dashboard', 'main page'],
    'farmers': ['farmers', 'farmer list', 'farmers page', 'farmers list', 'farmer page'],
    'assets': ['assets', 'asset list', 'assets page', 'plots', 'plot list', 'asset page', 'fields'],
    'tasks': ['tasks', 'task list', 'tasks page', 'task page'],
    'reports': ['reports', 'reports page', 'report page', 'bulletins', 'regional bulletins'],
    'alerts': ['alerts', 'alert page', 'alerts page', 'alert history'],
    'filters': ['filters', 'filter', 'asset filter'],
    'sort': ['sort', 'sort options', 'sorting'],
    'weather_tab': ['weather and climate', 'weather & climate', 'climate'],
  };

  Intent parse(String raw, {ParseContext ctx = const ParseContext()}) {
    final t = _clean(TextNormalizer.normalize(TurnEndpointer.stripFillers(raw)));
    if (t.isEmpty) return const Intent(IntentType.unknown);

    // ----- replies to a pending question come first
    if (ctx.awaitingYesNo) {
      if (_yes.hasMatch(t)) return const Intent(IntentType.yes);
      if (_no.hasMatch(t)) return const Intent(IntentType.no);
    }
    if (ctx.awaitingChoice) {
      final c = _choice(t);
      if (c != null) return Intent(IntentType.openEntity, {'choice': c});
    }

    if (RegExp(r'^(stop|cancel|never ?mind|forget it|exit|close|quit|that.?s all|thank you|thanks)\b').hasMatch(t)) {
      return const Intent(IntentType.stop);
    }
    if (RegExp(r'^(go )?back$|^go to previous|^previous screen').hasMatch(t)) {
      return const Intent(IntentType.back);
    }
    if (RegExp(r'\b(help|what can you do|how do i use|what can i say|commands)\b').hasMatch(t)) {
      return const Intent(IntentType.help);
    }
    if (RegExp(r'\b(change|switch|select|download)\b.*\blanguage\b|\blanguage (pack|settings)\b|^(speak|talk) in\b').hasMatch(t)) {
      return const Intent(IntentType.changeLanguage);
    }
    if (RegExp(r'^(hi|hello|hey|namaste|good (morning|afternoon|evening))$').hasMatch(t)) {
      return const Intent(IntentType.greeting);
    }

    // ----- form control (only meaningful on a form)
    if (ctx.formActive) {
      if (RegExp(r"\b(what.?s|what is|what are|anything|which (fields|ones)|how many fields)\b.*\b(left|remaining|pending|missing|empty|required)\b|^(what.?s )?(left|remaining|pending)\??$").hasMatch(t)) {
        return const Intent(IntentType.whatsLeft);
      }
      if (RegExp(r'\b(read (it )?back|read (out|all)|what have you filled|repeat (the )?(details|everything)|review)\b').hasMatch(t)) {
        return const Intent(IntentType.readBack);
      }
      if (RegExp(r'^(submit|save|done|finish|complete|that.?s it|send)\b(?!.*\bdraft\b)').hasMatch(t) ||
          RegExp(r'\b(submit|save) (the |this )?(form|farmer|asset|alert|details)\b').hasMatch(t)) {
        return const Intent(IntentType.submit);
      }
      if (RegExp(r'\b(save|keep) (as |it as |a )?draft\b').hasMatch(t)) {
        return const Intent(IntentType.saveDraft);
      }
      final clear = RegExp(r'^(clear|remove|delete|erase|empty|reset) (the )?(.+?)( field)?$').firstMatch(t);
      if (clear != null) return Intent(IntentType.clearField, {'field': clear.group(3)!});
      if (RegExp(r'\b(use|take|fetch|get|pick) (my |the )?(current |present |gps )?location\b|\bcurrent location\b').hasMatch(t)) {
        return const Intent(IntentType.useCurrentLocation);
      }
      if (RegExp(r'^(take|add|capture|click) (a )?(photo|photos|picture|pictures|image|images)\b').hasMatch(t)) {
        return const Intent(IntentType.takePhotos);
      }
    }

    // ----- creation flows (may carry inline details)
    final addFarmer = RegExp(r'^(add|create|register|new|enroll|onboard)( a| the)?( new)? farmer\b(.*)$').firstMatch(t);
    if (addFarmer != null) return Intent(IntentType.addFarmer, {'rest': addFarmer.group(4)!.trim()});
    final addAsset = RegExp(r'^(add|create|register|new)( a| an| the)?( new)? (asset|plot|field|farm)\b(.*)$').firstMatch(t);
    if (addAsset != null) return Intent(IntentType.addAsset, {'rest': addAsset.group(5)!.trim()});

    final raise = RegExp(r'^(?:raise|create|report|log|add|file|new|make)(?: an| a| the| one)?(?: new)? (?:alert|issue|problem|pest alert|disease alert|pest problem|pest attack|disease problem|disease|pest|infestation|pest issue|disease issue)s?\b(.*)$').firstMatch(t) ??
        RegExp(r'^(?:new alert|alert)$()').firstMatch(t) ??
        // "raise NO FA on begur plot 3", "raise test alert new alert for begur plot 4"
        RegExp(r'^raise\s+((?:(?!\b(?:on|for|in)\b).)+?(?:\s+alert)?\s+(?:on|for|in)\s+.+)$').firstMatch(t);
    if (raise != null) {
      final rest = raise.group(1)!.trim();
      final m = RegExp(r'^(?:of type |type |called |for type )?(.*?)(?:\s*(?:for|on|in) (?:the )?(?:asset |plot )?(.+))?$').firstMatch(rest);
      return Intent(IntentType.raiseAlert, {
        if ((m?.group(1) ?? '').isNotEmpty) 'alertType': m!.group(1)!,
        if ((m?.group(2) ?? '').isNotEmpty) 'asset': m!.group(2)!,
      });
    }
    // Keyword match for the main flows, tolerant of mishearings
    // ("race an alert for begur plot 4 CA 1", "let's add in farmer ...").
    final kw = _keywordFlow(t, onForm: ctx.formActive);
    if (kw != null) return kw;

    if (ctx.route == 'select_alert_type') {
      final sel = RegExp(r'^(select|choose|pick|use)?\s*(the )?(.+?)( alert)?( type)?$').firstMatch(t);
      if (sel != null) return Intent(IntentType.selectAlertType, {'name': sel.group(3)!});
    }

    if (RegExp(r'^(fill|do|complete|start|bulk fill)( a| the)? (task|tasks)\b').hasMatch(t)) {
      final m = RegExp(r'\b(?:for|on) (.+)$').firstMatch(t);
      return Intent(IntentType.fillTask, {if (m != null) 'assets': m.group(1)!});
    }
    if (ctx.route == 'fill_task') {
      if (RegExp(r'^(select|choose) all\b').hasMatch(t)) return const Intent(IntentType.selectAll);
      if (RegExp(r'^(next|continue|proceed|go ahead)\b').hasMatch(t)) return const Intent(IntentType.next);
      if (RegExp(r'^modify( selection)?|^change selection').hasMatch(t)) return const Intent(IntentType.modifySelection);
      final sel = RegExp(r'^(select|choose|pick|tick|check|add)\s+(.+)$').firstMatch(t);
      if (sel != null) return Intent(IntentType.selectAssets, {'names': sel.group(2)!});
    }

    // ----- task questions ("list all my tasks", "what do I have to do today",
    // "unscheduled tasks on begur plot 4")
    final tq = _taskQuery(t);
    if (tq != null && (!ctx.formActive || RegExp(r'\btasks?\b').hasMatch(t))) return tq;

    // ----- sorting / filtering
    final sort = _sort(t);
    if (sort != null) return Intent(IntentType.sort, {'sort': sort});
    if (RegExp(r'^(clear|remove|reset) (all )?(the )?filters?\b').hasMatch(t)) {
      return const Intent(IntentType.clearFilters);
    }
    final filter = RegExp(r'^(filter|show only|only show|show me only|filter by|filter for)\s+(?:by )?(?:crop |variety |crop variety )?(.+?)( assets| plots)?$').firstMatch(t);
    if (filter != null && !_isScreen(filter.group(2)!)) {
      return Intent(IntentType.filter, {'value': filter.group(2)!});
    }

    // ----- questions
    final q = _question(t);
    if (q != null) return q;

    // ----- search ("open assets and search begur plot 4", "find farmer gopal")
    final search = _search(t);
    if (search != null) return search;

    // ----- navigation
    final nav = RegExp(r'^(open|go to|goto|show|take me to|navigate to|switch to|launch|view|display)( the| my| all)?\s+(.+?)( page| screen| tab| section)?$').firstMatch(t);
    if (nav != null) {
      final target = nav.group(3)!.trim();
      final screen = _screen(target);
      if (screen != null) {
        if (screen == 'weather_tab') return const Intent(IntentType.openReport, {'tab': 'weather'});
        return Intent(IntentType.navigate, {'screen': screen});
      }
      final rep = _report(target);
      if (rep != null) return rep;
      return Intent(IntentType.openEntity, {'query': target});
    }
    final bare = _screen(t);
    if (bare != null) return Intent(IntentType.navigate, {'screen': bare});

    if (ctx.formActive) return Intent(IntentType.formFill, {'text': raw});
    final rep = _report(t);
    if (rep != null) return rep;
    return Intent(IntentType.unknown, {'text': t});
  }

  static final _lead = RegExp(
      r'^(hey|hi|hello|ok|okay|so|alright|all right|well|now|then|and|also|right|um|uh|'
      r'grow assistant|grow|assistant|please|kindly|just|quickly|'
      r'can you|could you|would you|will you|can we|could we|shall we|can i|could i|may i|'
      r'i want to|i wanna|i want you to|i would like to|i.?d like to|i need to|i have to|i must|we need to|we want to|'
      r'let.?s|let us|lets|help me|go ahead and|try to|i am going to|i.?m going to|gonna|(?:start|begin|go)(?= \w+ing\b))\b[\s,.!?]*');

  /// Drops lead-ins and politeness so "Okay. Let's add a farmer, please"
  /// reads as "add a farmer"; turns "adding" into "add".
  static String _clean(String input) {
    var t = input.toLowerCase().replaceAll(RegExp(r'[.!?]+$'), '').trim();
    for (var i = 0; i < 6; i++) {
      final next = t.replaceFirst(_lead, '').trim();
      if (next == t || next.isEmpty) break;
      t = next;
    }
    t = t
        .replaceAllMapped(RegExp(r'^(add|creat|rais|report|fill|register|open|search)(?:ing)\b'),
            (m) => const {'creat': 'create', 'rais': 'raise'}[m[1]] ?? m[1]!)
        .replaceAll(RegExp(r'[\s,]+(please|for me|now|right now|here|in this|in here|in it|on this|thanks|thank you)$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return t;
  }

  static const _raiseVerbs = r'raise|raised|raising|race|races|raced|raze|rays|ray|rise|rice|praise|phrase|reyes|create|report|log|file|new|make|put|send|give';
  static const _alertWords = r'alerts?|alart|allert|elert|olert|alarm|a lert';
  static const _strongAdd = r'add|adding|added|create|creating|register|registering|enroll|enrol|enrolling|onboard|new|make';
  static const _weakAdd = r'ad|at|and|had|odd|aid|ed|edit';
  static const _farmerWords = r'farmers?|formers?|farmar|farmor|framers?|famers?|kisan|kissan';
  static const _assetWords = r'assets?|acid|assit|asit|a set|plots?|fields?|farm|farmland|land parcel';
  static final _queryStart = RegExp(
      r'^(any|show|list|how|what|whats|which|who|where|when|check|see|view|open|display|find|search|look|is there|are there|tell me|give me|get|fetch|count|number of)\b');

  /// The main flows found by their keywords anywhere in the sentence.
  Intent? _keywordFlow(String t, {required bool onForm}) {
    if (_queryStart.hasMatch(t)) return null;
    final words = t.split(' ');
    int at(RegExp re) {
      for (var i = 0; i < words.length; i++) {
        if (re.hasMatch(words.skip(i).take(2).join(' '))) return i;
      }
      return -1;
    }

    // The verb must come shortly before the object word ("raise an alert",
    // "add in a new farmer"); weak, look-alike verbs only at the start.
    bool verbBefore(int objectAt, String strong, [String? weak]) {
      for (var i = objectAt - 1; i >= 0 && i >= objectAt - 4; i--) {
        final w = words[i];
        if (RegExp('^($strong)\$').hasMatch(w)) return !onForm || i <= 1;
        // "at a farmer", "add in new farmer" - but not "weather at begur plot 4".
        if (weak != null && i == 0 && RegExp('^($weak)\$').hasMatch(w) &&
            words.sublist(1, objectAt).every((x) => const {'a', 'an', 'the', 'new', 'in', 'one', 'another', 'uh', 'um'}.contains(x))) {
          return true;
        }
      }
      return false;
    }

    String after(int i) => words.skip(i + 1).join(' ').trim();

    final alertAt = at(RegExp('^($_alertWords)\\b'));
    if (alertAt >= 0 && verbBefore(alertAt, _raiseVerbs)) {
      final rest = after(alertAt).replaceFirst(RegExp(r'^(alert\s+)'), '');
      final plot = RegExp(r'^(?:.*?\b)?(?:for|on|in|at|of)\s+(?:the\s+)?(?:plot\s+|asset\s+|field\s+)?(.+)$').firstMatch(rest)?.group(1);
      return Intent(IntentType.raiseAlert, {if (plot != null && plot.isNotEmpty) 'asset': plot});
    }
    final farmerAt = at(RegExp('^($_farmerWords)\\b'));
    if (farmerAt >= 0 && verbBefore(farmerAt, _strongAdd, _weakAdd)) {
      return Intent(IntentType.addFarmer, {'rest': after(farmerAt)});
    }
    final assetAt = at(RegExp('^($_assetWords)\\b'));
    if (assetAt >= 0 && verbBefore(assetAt, _strongAdd, _weakAdd)) {
      return Intent(IntentType.addAsset, {'rest': after(assetAt)});
    }
    return null;
  }

  Intent? _taskQuery(String t) {
    final mentionsTasks = RegExp(r'\b(tasks?|to ?dos?|to-dos?|activities|activity|jobs?|work)\b').hasMatch(t) ||
        RegExp(r'\b(what|anything) (do i have|i have|have i got) to do\b|\bwhat.?s (on|planned)\b.*\b(today|tomorrow)\b|\b(my )?(schedule|agenda|plan) (for )?(today|tomorrow)\b').hasMatch(t);
    if (!mentionsTasks) return null;
    // Commands, not questions.
    if (RegExp(r'^(fill|do|complete|start|bulk fill|open|go to|goto|take me to|navigate to|switch to)\b').hasMatch(t) &&
        !RegExp(r'\b(today|tomorrow|scheduled|unscheduled|pending|overdue|due|all)\b').hasMatch(t)) {
      return null;
    }
    if (RegExp(r'\bwork\b').hasMatch(t) && !RegExp(r'\b(today|tomorrow|pending|my work|work (for|on))\b').hasMatch(t)) return null;
    final kind = RegExp(r'\b(unscheduled|un scheduled|non scheduled|ad ?hoc|unplanned)\b').hasMatch(t)
        ? 'unscheduled'
        : RegExp(r'\b(scheduled|planned|calendar)\b').hasMatch(t)
            ? 'scheduled'
            : 'all';
    final when = RegExp(r'\b(today|todays|today.?s|daily|this day|for the day)\b').hasMatch(t)
        ? 'today'
        : RegExp(r'\b(tomorrow)\b').hasMatch(t)
            ? 'tomorrow'
            : RegExp(r'\b(overdue|missed|late|pending|delayed)\b').hasMatch(t)
                ? 'overdue'
                : RegExp(r'\b(upcoming|next|coming|this week|later)\b').hasMatch(t)
                    ? 'upcoming'
                    : 'all';
    final plot = RegExp(r'\b(?:on|for|of|in|at)\s+(?:the\s+)?(?:asset\s+|plot\s+|field\s+)?(?!today|tomorrow|the day|this week)(.+?)\??$').firstMatch(t)?.group(1);
    return Intent(IntentType.tasksQuery, {'kind': kind, 'when': when, if (plot != null) 'asset': plot});
  }

  bool _isScreen(String s) => _screen(s) != null;

  String? _screen(String target) {
    final s = target.replaceAll(RegExp(r'^(the|my|all) '), '').trim();
    for (final e in _screenWords.entries) {
      if (e.value.contains(s)) return e.key;
    }
    if (s == 'add farmer' || s == 'add farmer page' || s == 'farmer form') return 'add_farmer';
    if (s == 'add asset' || s == 'add plot' || s == 'asset form') return 'add_asset';
    if (s == 'fill task' || s == 'fill tasks') return 'fill_task';
    if (s == 'notifications') return 'notifications';
    return null;
  }

  String? _choice(String t) {
    const ord = {
      'first': '1', 'second': '2', 'third': '3', 'fourth': '4', 'fifth': '5', 'sixth': '6',
      'last': 'last', 'final': 'last', 'bottom': 'last', 'top': '1', 'middle': '2',
      '1st': '1', '2nd': '2', '3rd': '3', '4th': '4', '5th': '5', '6th': '6', 'one': '1',
    };
    // "the second one", "second 1" (normaliser turns one into 1), "number 2",
    // "option 3", "go with the final one", "I'll take the last option"
    final c = t
        .replaceAll(RegExp(r'^(select|choose|pick|take|tick|use|open|go with|go for|i.?ll take|i will take|i want|i choose|i pick|it.?s|its|make it)\s+'), '')
        .replaceAll(RegExp(r'^(the |number |option |no\.? |choice |item )+'), '')
        .replaceAll(RegExp(r' (one|1|option|choice|item|entry|plot|type|alert|please)$'), '')
        .replaceAll(RegExp(r' (one|1|option|choice|item|entry)$'), '')
        .trim();
    if (ord.containsKey(c)) return ord[c];
    final m = RegExp(r'^(\d)$').firstMatch(c);
    return m?.group(1);
  }

  String? _sort(String t) {
    if (!RegExp(r'\b(sort|order|arrange)\b').hasMatch(t)) return null;
    if (RegExp(r'\b(z to a|descending name|reverse alphabetical)\b').hasMatch(t)) return 'nameZa';
    if (RegExp(r'\b(name|a to z|alphabetical|alphabetically)\b').hasMatch(t)) return 'nameAz';
    if (RegExp(r'\b(area|size)\b').hasMatch(t)) {
      return RegExp(r'\b(max to min|largest|biggest|high to low|descending|decreasing)\b').hasMatch(t) ? 'areaMaxMin' : 'areaMinMax';
    }
    if (RegExp(r'\b(oldest|old to new|oldest first)\b').hasMatch(t) &&
        !RegExp(r'newest (to|-) oldest|newest first').hasMatch(t)) {
      return 'oldest';
    }
    if (RegExp(r'\b(newest|latest|recent|date|creation)\b').hasMatch(t)) return 'newest';
    return 'open';
  }

  Intent? _search(String t) {
    final m = RegExp(r'^(?:(?:open|go to|show)( the)? (assets?|plots?|farmers?)( page| list)?( and| then)? )?(?:search|find|look for|look up|locate|search for)( for)?( the)?\s*(asset|plot|farmer|assets|farmers|plots)?\s+(.+?)(?: in (assets|farmers|plots))?$').firstMatch(t);
    if (m == null) return null;
    final scopeWord = m.group(2) ?? m.group(7) ?? m.group(9) ?? '';
    final scope = scopeWord.startsWith('farmer') ? 'farmers' : scopeWord.isEmpty ? '' : 'assets';
    var query = m.group(8)!.trim();
    query = query.replaceAll(RegExp(r'^(for|the|asset|plot|farmer)\s+'), '');
    return Intent(IntentType.search, {'scope': scope, 'query': query});
  }

  Intent? _report(String t) {
    if (RegExp(r'\b(bulletin|boletin|boletín|presas|alertas|reportes|pdf|xlsx|file|document|monitoreo)\b').hasMatch(t)) {
      final name = t.replaceAll(RegExp(r'^(open|show|view|read)( the)?\s+'), '');
      return Intent(IntentType.openReport, {'name': name});
    }
    return null;
  }

  Intent? _question(String t) {
    final isQ = RegExp(r'^(what|whats|what.?s|how|how many|how much|which|who|when|where|is|are|does|do|any|tell me|give me|show me|list|get|check|fetch)\b').hasMatch(t);
    final subject = RegExp(r'\b(?:of|for|on|in|at|about)\s+(?:the\s+)?(?:asset\s+|plot\s+|farmer\s+)?(.+?)\??$').firstMatch(t)?.group(1);

    // Farm intelligence (works with or without a question word).
    for (final e in {
      'cropHealth': r'\b(crop health|plant health|health of|ndvi|crop condition|how healthy|crop status)\b',
      'yield': r'\b(yield|growth|harvest estimate|production estimate|crop stage)\b',
      'advisory': r'\b(advisory|advice|recommendation|what should i do)\b',
      'weather': r'\b(weather|temperature|rain|rainfall|forecast|humidity|climate)\b',
    }.entries) {
      if (RegExp(e.value).hasMatch(t) && !RegExp(r'\balerts?\b').hasMatch(t)) {
        return Intent(IntentType.intelligenceQuery, {'kind': e.key, if (subject != null) 'asset': subject});
      }
    }
    if (RegExp(r'\b(alerts?|pests?|disease|diseases|infestation)\b').hasMatch(t) && (isQ || t.startsWith('alerts'))) {
      return Intent(IntentType.alertsQuery, {if (subject != null) 'asset': subject});
    }
    if (!isQ) return null;

    final count = RegExp(r'^how many (farmers|assets|plots|tasks|alerts|projects)').firstMatch(t);
    if (count != null) {
      return Intent(IntentType.countQuery, {'entity': count.group(1)!, if (subject != null) 'subject': subject});
    }
    if (RegExp(r'\b(pending|due|open|my) tasks?\b|\btasks? (for|on|of)\b|\bwhat tasks\b').hasMatch(t)) {
      return Intent(IntentType.tasksQuery, {if (subject != null) 'asset': subject});
    }
    final field = {
      'owner': r'\b(who owns|owner|owned by|belongs to|whose)\b',
      'soil': r'\bsoil\b',
      'irrigation': r'\birrigation\b',
      'sowing': r'\b(sowing|sown|planting date|sowing date)\b',
      'area': r'\b(area|size|acre|acres|how big)\b',
      'crop': r'\b(crop variety|variety|which crop|what crop|crop)\b',
      'location': r'\b(where is|location|address|located)\b',
    };
    for (final e in field.entries) {
      if (RegExp(e.value).hasMatch(t)) {
        var s = subject;
        if (e.key == 'owner') {
          s ??= RegExp(r'(?:who owns|whose is)\s+(?:the\s+)?(?:asset\s+|plot\s+)?(.+?)\??$').firstMatch(t)?.group(1);
        }
        if (e.key == 'location' && s == null) {
          s = RegExp(r'^where is\s+(?:the\s+)?(?:asset\s+|plot\s+)?(.+?)\??$').firstMatch(t)?.group(1);
        }
        return Intent(IntentType.assetFieldQuery, {'field': e.key, if (s != null) 'asset': s});
      }
    }
    final farmer = RegExp(r'\b(?:farmer|mobile number of|phone number of|contact of|details of)\s+(.+?)\??$').firstMatch(t);
    if (farmer != null && RegExp(r'\b(details|mobile|phone|contact|farmer)\b').hasMatch(t)) {
      return Intent(IntentType.farmerQuery, {'name': farmer.group(1)!});
    }
    if (RegExp(r'^(list|show me|give me) (all )?(the )?(farmers|assets|plots)').hasMatch(t)) {
      final e = RegExp(r'(farmers|assets|plots)').firstMatch(t)!.group(1)!;
      return Intent(IntentType.countQuery, {'entity': e, 'list': 'true'});
    }
    return null;
  }
}
