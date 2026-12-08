import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../data/models.dart';
import '../../forms/form_schema.dart';
import '../../forms/form_session.dart';
import '../form_fill/field_extractor.dart';
import '../form_fill/form_merger.dart';
import '../language/language_pack_manager.dart';
import '../language/hinglish.dart';
import '../language/languages.dart';
import '../nlu/fuzzy.dart';
import '../nlu/date_parser.dart';
import '../nlu/intent.dart';
import '../nlu/intent_parser.dart';
import '../nlu/text_normalizer.dart';
import '../speech/continuous_listener.dart';
import '../speech/speech_engine.dart';
import 'prompts.dart';

enum AgentPhase { idle, listening, thinking, speaking, downloading }

enum MessageFrom { user, agent }

class ChatMessage {
  ChatMessage(this.from, this.text, {this.review});
  final MessageFrom from;
  final String text;
  final FillReview? review;
}

/// Snapshot of a form for the review card in the assistant panel.
class FillReview {
  FillReview({
    required this.formTitle,
    required this.filled,
    required this.doubtful,
    required this.missing,
    required this.mediaNeeded,
  });
  final String formTitle;
  final List<MapEntry<String, String>> filled;
  final List<({String label, String value, String note})> doubtful;
  final List<String> missing;
  final List<String> mediaNeeded;
}

class Choice {
  Choice(this.label, this.subtitle, this.onPick);
  final String label;
  final String subtitle;
  final Future<AgentReply> Function() onPick;
}

class AgentReply {
  AgentReply(this.speech, {this.suggestions = const [], this.review, this.choices, this.listenAfter = true});
  final String speech;
  final List<String> suggestions;
  final FillReview? review;
  final List<Choice>? choices;
  final bool listenAfter;
}

enum _PendingKind { none, yesNo, choice, language }

/// The Grow voice assistant: owns the conversation, turns intents into app
/// actions through [AppState], and keeps the user informed at every step.
class VoiceAgent extends ChangeNotifier {
  VoiceAgent({
    required this.app,
    required SpeechEngine engine,
    required this.speaker,
    required this.languages,
    DateTime Function()? clock,
  })  : listener = ContinuousListener(engine),
        _clock = clock ?? DateTime.now {
    listener.partials.listen((p) {
      livePartial = p;
      notifyListeners();
    });
    listener.levels.listen((l) {
      level = l;
      notifyListeners();
    });
  }

  final AppState app;
  final ContinuousListener listener;
  final Speaker speaker;
  final LanguagePackManager languages;
  final DateTime Function() _clock;
  final _parser = IntentParser();
  final _merger = FormMerger();

  // ------------------------------------------------------------ UI state
  bool panelOpen = false;
  bool showKeyboard = false;
  bool showLanguagePicker = false;
  LanguageInfo? suggestedLanguage;
  AgentPhase phase = AgentPhase.idle;
  String livePartial = '';
  double level = 0;
  final List<ChatMessage> messages = [];
  List<String> suggestions = [];
  List<Choice> choices = [];
  bool _greeted = false;
  int _misunderstood = 0;

  // ------------------------------------------------------------ dialogue state
  _PendingKind _pending = _PendingKind.none;
  Future<AgentReply> Function()? _onYes;
  Future<AgentReply> Function()? _onNo;

  /// While choosing, free speech can still answer ("5 December").
  Future<AgentReply>? Function(String text)? _freeform;

  Prompts get _p => Prompts(languages.activePack);
  String get _locale => languages.active.localeId;

  // ============================================================ lifecycle
  /// Entry point: the floating mic. Opens the panel and starts listening
  /// at once, so the user can tap and speak. The greeting is shown, not
  /// spoken (speaking it would talk over the user); every reply after that
  /// is spoken.
  Future<void> open({String? context}) async {
    if (panelOpen) return;
    panelOpen = true;
    HapticFeedback.lightImpact();
    final form = app.activeForm;
    String greeting;
    if (!_greeted) {
      _greeted = true;
      greeting = form != null
          ? _p.t('form_intro', {'form': form.schema.title})
          : '${Prompts.salutation(_clock())} ${_p.t('greeting_first')}';
    } else {
      greeting = form != null ? _p.t('form_intro', {'form': form.schema.title}) : _p.t('greeting_return');
    }
    messages.add(ChatMessage(MessageFrom.agent, greeting));
    suggestions = Prompts.examplesFor(app.route);
    choices = [];
    notifyListeners();
    if (!showKeyboard) unawaited(_listen());
  }

  Future<void> close() async {
    panelOpen = false;
    showLanguagePicker = false;
    choices = [];
    _clearPending();
    await listener.cancel();
    await speaker.stop();
    phase = AgentPhase.idle;
    livePartial = '';
    notifyListeners();
  }

  /// Big mic button: barge-in while speaking, "done" while listening.
  Future<void> micTap() async {
    if (phase == AgentPhase.speaking) {
      await speaker.stop();
      unawaited(_listen());
    } else if (phase == AgentPhase.listening) {
      await listener.finish();
    } else if (phase == AgentPhase.idle) {
      unawaited(_listen());
    }
  }

  void toggleKeyboard() {
    showKeyboard = !showKeyboard;
    if (showKeyboard) listener.cancel();
    notifyListeners();
  }

  /// Typed input (noisy field, or a user who prefers text).
  Future<void> submitText(String text) async {
    if (text.trim().isEmpty) return;
    await listener.cancel();
    await handle(text, 1);
  }

  Future<void> _listen() async {
    if (!panelOpen) return;
    phase = AgentPhase.listening;
    livePartial = '';
    notifyListeners();
    final u = await listener.listenTurn(localeId: _locale, phrases: _vocabulary());
    if (!panelOpen) return;
    if (u == null) {
      phase = AgentPhase.idle;
      livePartial = '';
      notifyListeners();
      return;
    }
    await handle(u.text, u.confidence);
  }

  /// Domain words to bias the recogniser: plots, farmers, projects,
  /// alert types and the labels of the form on screen.
  List<String> _vocabulary() => [
        ...app.repo.assets.map((a) => a.name),
        ...app.repo.farmers.take(50).map((f) => f.name),
        ...app.repo.projects,
        ...app.repo.alertTypes.map((t) => t.name),
        ...?app.activeForm?.schema.fields.map((f) => f.label),
        if (languages.active.code == 'en' || languages.active.code == 'hi') ...Hinglish.hints,
      ];

  Future<void> _say(AgentReply r) async {
    messages.add(ChatMessage(MessageFrom.agent, r.speech, review: r.review));
    suggestions = r.suggestions;
    choices = r.choices ?? [];
    phase = AgentPhase.speaking;
    livePartial = '';
    notifyListeners();
    await speaker.speak(r.speech, localeId: _locale);
    if (!panelOpen) return;
    phase = AgentPhase.idle;
    notifyListeners();
    if (r.listenAfter && !showKeyboard && !showLanguagePicker) unawaited(_listen());
  }

  // ============================================================ turn handling
  /// Processes one user turn (spoken, typed or a tapped chip).
  Future<AgentReply> handle(String rawText, double confidence) async {
    messages.add(ChatMessage(MessageFrom.user, rawText));
    phase = AgentPhase.thinking;
    livePartial = '';
    notifyListeners();

    final english = languages.toEnglish(rawText);
    AgentReply reply;
    try {
      reply = await _respond(english, rawText, confidence);
    } catch (e, st) {
      debugPrint('Agent error: $e\n$st');
      reply = AgentReply('Something went wrong on my side. Please try again, or use the screen.');
    }
    await _say(reply);
    return reply;
  }

  Future<AgentReply> _respond(String text, String raw, double confidence) async {
    final form = app.activeForm;
    final ctx = ParseContext(
      route: app.route,
      formActive: form != null,
      awaitingYesNo: _pending == _PendingKind.yesNo || _pending == _PendingKind.language,
      awaitingChoice: _pending == _PendingKind.choice,
    );
    var intent = _parser.parse(text, ctx: ctx);

    // 1. Speech in a language we have no pack for? Romanised Hinglish is
    // understood without the Hindi pack; the pack is offered for Devanagari
    // speech, or when the Hinglish made no sense.
    if (languages.active.bundled) {
      final foreign = Languages.detectForeign(raw);
      final hinglishOk = foreign?.code == 'hi' &&
          Hinglish.detect(raw) &&
          !foreign!.script!.hasMatch(raw) &&
          (intent.type != IntentType.unknown || (form != null && _looksLikeFormData(intent, text, form.schema)));
      if (foreign != null && !foreign.bundled && !hinglishOk) return _offerLanguage(foreign);
    }

    // 2. Answer to a pending question.
    if (_pending == _PendingKind.yesNo || _pending == _PendingKind.language) {
      if (intent.type == IntentType.yes) {
        final f = _onYes;
        _clearPending();
        if (f != null) return f();
      } else if (intent.type == IntentType.no) {
        final f = _onNo;
        _clearPending();
        return f != null ? f() : AgentReply(_p.t('cancelled'), suggestions: Prompts.examplesFor(app.route));
      }
      _clearPending();
    }
    if (_pending == _PendingKind.choice && _freeform != null) {
      final r = _freeform!(text);
      if (r != null) {
        _clearPending();
        choices = [];
        return r;
      }
    }
    if (_pending == _PendingKind.choice && choices.isNotEmpty) {
      final picked = _pickChoice(intent, text);
      if (picked != null) {
        _clearPending();
        choices = [];
        return picked.onPick();
      }
      if (intent.type == IntentType.unknown || intent.type == IntentType.formFill) {
        return AgentReply('Which one? Say the number or the name.', choices: choices);
      }
      _clearPending();
    }

    // 3. On a form, values beat look-alike commands ("comment: rain damage").
    if (form != null && _looksLikeFormData(intent, text, form.schema)) {
      intent = Intent(IntentType.formFill, {'text': text});
    }

    final reply = await _dispatch(intent, text, confidence);
    if (intent.type == IntentType.unknown) {
      _misunderstood++;
      if (_misunderstood >= 2 && languages.active.bundled && (confidence > 0 && confidence < 0.6)) {
        _misunderstood = 0;
        return _offerLanguage(null);
      }
    } else {
      _misunderstood = 0;
    }
    return reply;
  }

  bool _looksLikeFormData(Intent intent, String text, FormSchema schema) {
    const commandLike = {
      IntentType.formFill, IntentType.whatsLeft, IntentType.readBack, IntentType.submit,
      IntentType.saveDraft, IntentType.clearField, IntentType.useCurrentLocation,
      IntentType.takePhotos, IntentType.stop, IntentType.help, IntentType.back,
      IntentType.yes, IntentType.no, IntentType.changeLanguage, IntentType.navigate,
      IntentType.addFarmer, IntentType.addAsset, IntentType.selectAlertType,
    };
    if (commandLike.contains(intent.type)) return false;
    return FieldExtractor(now: _clock()).extract(text, schema).updates.isNotEmpty;
  }

  Choice? _pickChoice(Intent intent, String text) {
    final c = intent['choice'];
    if (c != null) {
      if (c == 'last') return choices.last;
      final i = int.tryParse(c);
      if (i != null && i >= 1 && i <= choices.length) return choices[i - 1];
    }
    final best = Fuzzy.best(text, choices, (Choice ch) => ch.label);
    return best != null && best.value >= 0.75 ? best.key : null;
  }

  void _clearPending() {
    _pending = _PendingKind.none;
    _onYes = null;
    _onNo = null;
    _freeform = null;
  }

  AgentReply _ask(String speech, Future<AgentReply> Function() onYes,
      {Future<AgentReply> Function()? onNo, List<String> suggestions = const ['Yes', 'No']}) {
    _pending = _PendingKind.yesNo;
    _onYes = onYes;
    _onNo = onNo;
    return AgentReply(speech, suggestions: suggestions);
  }

  AgentReply _choose(String speech, List<Choice> list) {
    _pending = _PendingKind.choice;
    return AgentReply(speech, choices: list);
  }

  // ============================================================ dispatch
  Future<AgentReply> _dispatch(Intent i, String text, double confidence) async {
    switch (i.type) {
      case IntentType.greeting:
        return AgentReply(_p.t('greeting_return'), suggestions: Prompts.examplesFor(app.route));
      case IntentType.help:
        final ex = Prompts.examplesFor(app.route);
        return AgentReply('On ${Prompts.screenName(app.route)} you can say: ${Prompts.join(ex)}.', suggestions: ex);
      case IntentType.stop:
      case IntentType.cancel:
        unawaited(Future<void>.delayed(const Duration(milliseconds: 900), close));
        return AgentReply('Okay. Tap the mic whenever you need me.', listenAfter: false);
      case IntentType.back:
        app.back();
        return AgentReply('Going back.');
      case IntentType.changeLanguage:
        return _offerLanguage(null);
      case IntentType.yes:
      case IntentType.no:
        return AgentReply(_p.t('greeting_return'), suggestions: Prompts.examplesFor(app.route));

      case IntentType.navigate:
        return _navigate(i['screen']!);
      case IntentType.search:
        return _search(i['scope'] ?? '', i['query'] ?? '');
      case IntentType.openEntity:
        return _openEntity(i['query'] ?? text);
      case IntentType.sort:
        return _sort(i['sort']!);
      case IntentType.filter:
        return _filter(i['value']!);
      case IntentType.clearFilters:
        app.setVarietyFilter({});
        return AgentReply('Filters cleared. Showing all ${app.visibleAssets.length} assets.');

      case IntentType.addFarmer:
        final s = app.openAddFarmer();
        final rest = i['rest'] ?? '';
        if (rest.isNotEmpty) return _fill(s, rest, confidence, intro: 'Opened Add Farmer. ');
        return AgentReply(_p.t('form_intro', {'form': 'farmer'}), suggestions: Prompts.examplesFor('add_farmer'));
      case IntentType.addAsset:
        final s = app.openAddAsset();
        final rest = i['rest'] ?? '';
        if (rest.isNotEmpty) return _fill(s, rest, confidence, intro: 'Opened Add Asset. ');
        return AgentReply(_p.t('form_intro', {'form': 'asset'}), suggestions: Prompts.examplesFor('add_asset'));
      case IntentType.raiseAlert:
        return _raiseAlert(i['alertType'], i['asset'], text);
      case IntentType.selectAlertType:
        final a = app.currentAsset;
        if (a == null) return _raiseAlert(i['name'], null, text);
        return _raiseAlert(i['name'], a.name, text);

      case IntentType.fillTask:
        app.openFillTask();
        final names = i['assets'];
        if (names != null) return _selectTaskAssets(names, open: false);
        return AgentReply('Opened Fill Task. Which assets? Say their names, or "select all".',
            suggestions: Prompts.examplesFor('fill_task'));
      case IntentType.selectAssets:
        return _selectTaskAssets(i['names']!);
      case IntentType.selectAll:
        app.selectAllTaskAssets();
        return AgentReply('Selected all ${app.taskSelection.length} assets. Say next to see common tasks.');
      case IntentType.next:
        return _taskNext();
      case IntentType.modifySelection:
        app.setTaskStep(false);
        return AgentReply('Okay, change the selection. Say the asset names to select or unselect.');

      case IntentType.openReport:
        return _openReport(i);

      case IntentType.formFill:
        final f = app.activeForm;
        if (f == null) return _notUnderstood(text);
        return _fill(f, i['text'] ?? text, confidence);
      case IntentType.whatsLeft:
        return _summary(app.activeForm!, onlyLeft: true);
      case IntentType.readBack:
        return _readBack(app.activeForm!);
      case IntentType.submit:
        return _submit();
      case IntentType.saveDraft:
        final d = app.topScreen?.saveDraft;
        if (d == null) return AgentReply('This form has no draft option. You can say submit.');
        await d();
        return AgentReply('Saved as draft.', listenAfter: false);
      case IntentType.clearField:
        return _clearField(i['field']!);
      case IntentType.useCurrentLocation:
        final f = app.topScreen?.useLocation;
        if (f == null) return AgentReply('This form has no address.');
        f();
        return AgentReply('Filled the address from your current location. Please check it on screen.',
            review: _review(app.activeForm!));
      case IntentType.takePhotos:
        return AgentReply(_p.t('photos'));

      case IntentType.countQuery:
        return _count(i);
      case IntentType.assetFieldQuery:
        return _assetField(i['field']!, i['asset'], text);
      case IntentType.intelligenceQuery:
        return _intelligence(i['kind']!, i['asset'], text);
      case IntentType.alertsQuery:
        return _alerts(i['asset'], text);
      case IntentType.tasksQuery:
        return _tasks(i['asset'], text);
      case IntentType.farmerQuery:
        return _farmer(i['name']!);
      case IntentType.unknown:
        return _notUnderstood(text);
    }
  }

  AgentReply _notUnderstood(String text) {
    final ex = Prompts.examplesFor(app.route);
    return AgentReply('${_p.t('not_understood')} You can say: ${Prompts.join(ex.take(2).toList())}.',
        suggestions: ex);
  }

  // ============================================================ navigation
  AgentReply _navigate(String screen) {
    switch (screen) {
      case 'home' || 'farmers' || 'assets' || 'tasks' || 'reports':
        app.goTab(screen);
        return AgentReply(_p.t('opening', {'screen': Prompts.screenName(screen)}),
            suggestions: Prompts.examplesFor(screen));
      case 'add_farmer':
        app.openAddFarmer();
        return AgentReply(_p.t('form_intro', {'form': 'farmer'}), suggestions: Prompts.examplesFor('add_farmer'));
      case 'add_asset':
        app.openAddAsset();
        return AgentReply(_p.t('form_intro', {'form': 'asset'}), suggestions: Prompts.examplesFor('add_asset'));
      case 'fill_task':
        app.openFillTask();
        return AgentReply('Opened Fill Task. Which assets? Say their names, or "select all".');
      case 'filters':
        app.openAssetFilter();
        return AgentReply('Opened Asset Filter. Say a crop or variety, for example broccoli or durum wheat.',
            suggestions: Prompts.examplesFor('asset_filter'));
      case 'sort':
        app.goTab('assets');
        app.setSortSheet(true);
        return AgentReply('How should I sort? Name a to z, declared area max to min, or newest first.',
            suggestions: const ['Name a to z', 'Area max to min', 'Newest first']);
      case 'weather_tab':
        app.goTab('reports');
        app.setReportsTab(1);
        return AgentReply(_p.t('opening', {'screen': 'Weather & Climate'}));
      case 'alerts':
        final a = app.currentAsset;
        if (a != null) {
          app.openAlerts(a);
          return _alertsReply(a);
        }
        return _choose('Alerts for which plot?', _assetChoices(app.repo.assets.take(3).toList(), (a) async {
          app.openAlerts(a);
          return _alertsReply(a);
        }));
      case 'notifications':
        return AgentReply('You have 17 unread notifications. Tap the bell to read them.');
    }
    return _notUnderstood(screen);
  }

  AgentReply _search(String scope, String query) {
    if (query.isEmpty) return AgentReply('What should I search for?');
    final assetHits = _rankAssets(query);
    final farmerHits = _rankFarmers(query);
    final aBest = assetHits.isEmpty ? 0.0 : assetHits.first.value;
    final fBest = farmerHits.isEmpty ? 0.0 : farmerHits.first.value;
    final useFarmers = scope == 'farmers' || (scope.isEmpty && (app.route == 'farmers' ? fBest >= aBest - 0.05 : fBest > aBest));

    if (useFarmers) {
      final hits = farmerHits.where((e) => e.value >= 0.7).map((e) => e.key).toList();
      app.goTab('farmers');
      app.setFarmerQuery(hits.length == 1 ? hits.first.name : query);
      if (hits.isEmpty) return AgentReply('${_p.t('no_match', {'query': query})} Try another name, or say add a new farmer.');
      if (hits.length == 1) {
        final f = hits.first;
        return AgentReply('Found ${f.name}, ${f.code}. ${f.assets} assets, ${f.projects} projects.');
      }
      return AgentReply('${_p.t('found_n', {'n': hits.length})} ${Prompts.join(hits.take(3).map((f) => f.name).toList())}.');
    }

    final hits = assetHits.where((e) => e.value >= 0.7).map((e) => e.key).toList();
    app.goTab('assets');
    if (hits.isEmpty) {
      app.setAssetQuery(query);
      return AgentReply('${_p.t('no_match', {'query': query})} I searched assets for "$query".');
    }
    app.setAssetQuery(hits.length == 1 ? hits.first.name : query);
    if (hits.length == 1) {
      final a = hits.first;
      return _ask('Found ${a.caName}, ${a.cropVariety}, owned by ${a.farmer}. Shall I open it?', () async {
        app.openAsset(a);
        return AgentReply('Opened ${a.caName}.', suggestions: Prompts.examplesFor('asset_details'));
      }, onNo: () async => AgentReply('Okay, it is on screen.'));
    }
    return _choose('${_p.t('found_n', {'n': hits.length})} Which one should I open?', _assetChoices(hits.take(4).toList(), (a) async {
      app.openAsset(a);
      return AgentReply('Opened ${a.caName}.', suggestions: Prompts.examplesFor('asset_details'));
    }));
  }

  Future<AgentReply> _openEntity(String query) async {
    final assets = _rankAssets(query).where((e) => e.value >= 0.72).toList();
    final farmers = _rankFarmers(query).where((e) => e.value >= 0.8).toList();
    if (assets.isNotEmpty &&
        (assets.length == 1 || assets[0].value - assets[1].value > 0.06) &&
        (farmers.isEmpty || assets.first.value >= farmers.first.value)) {
      final a = assets.first.key;
      app.openAsset(a);
      return AgentReply('Opened ${a.caName}. ${a.crop}, ${formatAcre(a.displayArea)}, owned by ${a.farmer}.',
          suggestions: Prompts.examplesFor('asset_details'));
    }
    if (assets.length > 1) {
      return _choose('I found ${assets.length} plots like "$query". Which one?',
          _assetChoices(assets.take(4).map((e) => e.key).toList(), (a) async {
        app.openAsset(a);
        return AgentReply('Opened ${a.caName}.', suggestions: Prompts.examplesFor('asset_details'));
      }));
    }
    if (farmers.isNotEmpty) return _search('farmers', farmers.first.key.name);
    final rep = _reportMatch(query);
    if (rep != null) return _openReport(Intent(IntentType.openReport, {'name': query}));
    return AgentReply('${_p.t('no_match', {'query': query})} You can say open assets, open farmers, or search for a plot name.');
  }

  AgentReply _sort(String key) {
    app.goTab('assets');
    if (key == 'open') return _navigate('sort');
    final s = AssetSort.values.firstWhere((v) => v.name == key);
    app.setSort(s);
    final first = app.visibleAssets.isEmpty ? '' : ' First is ${app.visibleAssets.first.caName}.';
    return AgentReply('Sorted by ${s.label}.$first');
  }

  AgentReply _filter(String value) {
    final options = <String>[
      ...app.repo.cropVarieties.keys,
      for (final v in app.repo.cropVarieties.values) ...v,
    ];
    final best = Fuzzy.best(value, options, (String o) => o);
    if (best == null || best.value < 0.7) {
      return AgentReply('There is no crop or variety called $value. Options include ${Prompts.join(options.take(3).toList())}.');
    }
    final name = best.key;
    final isCrop = app.repo.cropVarieties.containsKey(name);
    final set = <String>{name.toLowerCase(), if (isCrop) ...app.repo.cropVarieties[name]!.map((e) => e.toLowerCase())};
    app.goTab('assets');
    app.setVarietyFilter(set);
    final n = app.visibleAssets.length;
    return AgentReply('Showing $n ${n == 1 ? 'asset' : 'assets'} for $name.', suggestions: const ['Clear filters', 'Sort by area max to min']);
  }

  // ============================================================ alerts
  Future<AgentReply> _raiseAlert(String? typeQuery, String? assetQuery, String text) async {
    final asset = _resolveAsset(assetQuery, text);
    if (asset == null) {
      final reply = _choose('Which plot is the alert for? Say its name, or pick one below.',
          _assetChoices(app.repo.assets.take(4).toList(), (a) => _raiseAlert(typeQuery, a.name, '')));
      // Any plot can be named, not only the four shown.
      _freeform = (t) {
        if (RegExp(r'^(the |number |option )*(first|second|third|fourth|last|one|two|three|four|\d)\b').hasMatch(t.trim().toLowerCase())) return null;
        final hits = _rankAssets(t.replaceAll(RegExp(r'^(it.?s |for |on |the |plot |asset )+'), ''));
        if (hits.isEmpty || hits.first.value < 0.75) return null;
        return _raiseAlert(typeQuery, hits.first.key.name, '');
      };
      return reply;
    }
    AlertType? type;
    if (typeQuery != null && typeQuery.trim().isNotEmpty) {
      final b = Fuzzy.best(typeQuery, app.repo.alertTypes, (AlertType t) => t.name);
      if (b != null && b.value >= 0.7) type = b.key;
    }
    if (type == null) {
      if (app.route != 'select_alert_type') app.openSelectAlertType(asset);
      final types = app.repo.alertTypes;
      return _choose('Raising an alert on ${asset.caName}. Which type: ${Prompts.join(types.map((t) => '${t.name}, ${t.category}').toList())}?',
          [for (final t in types) Choice(t.name, t.category, () => _raiseAlert(t.name, asset.name, ''))]);
    }
    final replace = app.route == 'select_alert_type';
    final s = app.openRaiseAlert(asset, type, replace: replace);
    final advice = type.advice != '--' ? ' Advice: ${type.advice}.' : '';
    // Values said in the same breath ("raise NO FA on begur plot 4, 2 acres, 10 percent").
    final extra = FieldExtractor(now: _clock()).extract(text, s.schema);
    if (extra.updates.isNotEmpty) {
      return _fill(s, text, 1, intro: 'Raising ${type.label} on ${asset.caName}.$advice ');
    }
    return AgentReply('Raising ${type.label} on ${asset.caName}.$advice Tell me the affected area in acres, the harvest loss percent, and any comments.',
        suggestions: Prompts.examplesFor('raise_alert'));
  }

  AgentReply _alertsReply(Asset a) {
    if (a.alerts.isEmpty) {
      return _ask('${a.caName} is pest and disease free. There are no alerts. Do you want to raise one?',
          () => _raiseAlert(null, a.name, ''), onNo: () async => AgentReply('Okay.'));
    }
    final list = a.alerts.map((x) => '${x.type.name} on ${SpokenDateParser.format(x.raisedAt)}').toList();
    return AgentReply('${a.caName} has ${a.alerts.length} ${a.alerts.length == 1 ? 'alert' : 'alerts'}: ${Prompts.join(list.take(3).toList())}.');
  }

  Future<AgentReply> _alerts(String? assetQuery, String text) async {
    final a = _resolveAsset(assetQuery, text);
    if (a == null) {
      final withAlerts = app.repo.assets.where((x) => x.alerts.isNotEmpty).toList();
      if (withAlerts.isEmpty) return AgentReply('None of your ${app.repo.assets.length} plots have open alerts. Everything is pest and disease free.');
      return AgentReply('${withAlerts.length} plots have alerts: ${Prompts.join(withAlerts.map((x) => x.caName).take(3).toList())}.');
    }
    app.openAlerts(a);
    return _alertsReply(a);
  }

  // ============================================================ tasks
  AgentReply _selectTaskAssets(String names, {bool open = true}) {
    if (open && app.route != 'fill_task') app.openFillTask();
    final parts = names.split(RegExp(r',|\band\b|\balso\b|&')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    final picked = <String>[];
    final missed = <String>[];
    for (final p in parts) {
      final hits = _rankAssets(p);
      if (hits.isNotEmpty && hits.first.value >= 0.75) {
        app.toggleTaskAsset(hits.first.key.caName, true);
        picked.add(hits.first.key.caName);
      } else {
        missed.add(p);
      }
    }
    final buf = StringBuffer();
    if (picked.isNotEmpty) buf.write('Selected ${Prompts.join(picked)}. ');
    if (missed.isNotEmpty) buf.write("I couldn't find ${Prompts.join(missed)}. ");
    buf.write('${app.taskSelection.length} CAs selected. Say next when ready.');
    return AgentReply(buf.toString(), suggestions: const ['Next', 'Select all']);
  }

  AgentReply _taskNext() {
    if (app.taskSelection.isEmpty) return AgentReply('Select at least one asset first. Say an asset name, or select all.');
    app.setTaskStep(true);
    final tasks = app.commonTasks;
    if (tasks.isEmpty) {
      return AgentReply('No common tasks found that can be bulk filled across the selected assets. Say modify selection to change them.',
          suggestions: const ['Modify selection', 'Cancel']);
    }
    return _choose('${tasks.length == 1 ? 'There is 1 common task' : 'There are ${tasks.length} common tasks'}: ${Prompts.join(tasks)}. Which one?', [
      for (final t in tasks)
        Choice(t, 'Task plan', () async {
          app.selectedTaskPlan = t;
          app.toast('Opening $t for ${app.taskSelection.length} assets');
          return AgentReply('Opening $t for ${app.taskSelection.length} assets.');
        }),
    ]);
  }

  Future<AgentReply> _tasks(String? assetQuery, String text) async {
    final a = _resolveAsset(assetQuery, text);
    if (a != null) {
      if (a.tasks.isEmpty) return AgentReply('${a.caName} has no tasks.');
      return AgentReply('${a.caName} has ${a.tasks.length} ${a.tasks.length == 1 ? 'task' : 'tasks'}: ${Prompts.join(a.tasks)}.');
    }
    final plans = app.repo.taskPlans.keys.toList();
    return AgentReply('You have ${plans.length} task plans: ${Prompts.join(plans)}. Say fill task to bulk fill.');
  }

  // ============================================================ reports
  BulletinEntry? _reportMatch(String q) {
    final all = <BulletinEntry>[
      for (final e in app.repo.regionalBulletins) ...[e, ...e.children],
    ];
    final b = Fuzzy.best(q.replaceAll(RegExp(r'\b(folder|file|report|bulletin)\b'), ''), all, (BulletinEntry e) => e.name);
    return b != null && b.value >= 0.6 ? b.key : null;
  }

  AgentReply _openReport(Intent i) {
    app.goTab('reports');
    if (i['tab'] == 'weather') {
      app.setReportsTab(1);
      return AgentReply(_p.t('opening', {'screen': 'Weather & Climate'}));
    }
    final name = i['name'] ?? '';
    if (RegExp(r'^(regional )?bulletins?$').hasMatch(name)) {
      app.setReportsTab(0);
      return AgentReply(_p.t('opening', {'screen': 'Regional Bulletins'}));
    }
    final e = _reportMatch(name);
    app.setReportsTab(0);
    if (e == null) {
      final top = app.repo.regionalBulletins.take(3).map((b) => b.name).toList();
      return AgentReply('I could not find "$name" in Regional Bulletins. Folders include ${Prompts.join(top)}.');
    }
    if (e.isFolder) {
      app.openBulletinFolder(e.name);
      final n = e.children.length;
      return AgentReply('Opened ${e.name}. It has $n ${n == 1 ? 'file' : 'files'}${n > 0 ? ': ${e.children.first.name}' : ''}.');
    }
    app.toast('Opening ${e.name}');
    return AgentReply('Opening ${e.name}.');
  }

  // ============================================================ forms
  Future<AgentReply> _fill(FormSession s, String text, double confidence, {String intro = ''}) async {
    final res = FieldExtractor(now: _clock()).extract(text, s.schema);
    final report = _merger.apply(s, res, sttConfidence: confidence);
    final parts = <String>[];
    if (intro.isNotEmpty) parts.add(intro.trim());

    String lbl(FieldSpec f) => _p.label(f.key, f.label);
    String val(MergeChange c) => Prompts.speakDigits(c.value);

    if (report.heardNothing) {
      return AgentReply(
          "I didn't catch any ${s.schema.title} details. Try saying the field name and then the value, like: ${Prompts.examplesFor(app.route).first}.",
          suggestions: Prompts.examplesFor(app.route),
          review: _review(s));
    }
    if (report.filled.isNotEmpty) {
      final names = report.filled.map((c) => lbl(c.field)).toList();
      parts.add(_p.t('filled', {'list': names.length > 4 ? '${names.length} fields' : Prompts.join(names)}));
    }
    for (final c in report.corrected) {
      parts.add('Changed ${lbl(c.field)} to ${val(c)}.');
    }
    if (report.confirmedByRepeat.isNotEmpty) {
      parts.add('Confirmed ${Prompts.join(report.confirmedByRepeat.map((c) => lbl(c.field)).toList())}.');
    }
    if (!report.changedAnything && report.repeated.isNotEmpty) {
      parts.add('I already have ${Prompts.join(report.repeated.map((c) => lbl(c.field)).toList())}.');
    }
    for (final c in report.doubtful.take(2)) {
      var line = _p.t('check', {'field': lbl(c.field), 'value': val(c)});
      if (c.previous != null) {
        line = '${lbl(c.field)}: I now have ${val(c)}, earlier I had ${Prompts.speakDigits(c.previous!)}. Say yes to keep the new one.';
      } else if (c.note != null) {
        line = '${line.substring(0, line.length - 1)}, ${c.note}.';
      }
      parts.add(line);
    }
    if (report.doubtful.length > 2) parts.add('And ${report.doubtful.length - 2} more to check on screen.');
    for (final c in report.keptManual) {
      parts.add('You typed ${c.previous} for ${lbl(c.field)}, so I kept it. Say "change ${c.field.label.toLowerCase()} to ${c.value}" to replace it.');
    }
    if (report.notUnderstood.isNotEmpty) {
      final c = report.notUnderstood.first;
      final f = c.field;
      if (f.options.isNotEmpty) {
        parts.add("I couldn't match ${lbl(f)} \"${c.heardAs}\". Options are ${Prompts.join(f.options.take(3).toList())}.");
      } else {
        parts.add("I couldn't read ${lbl(f)}${c.note != null ? ', ${c.note}' : ''}.");
      }
    }
    final summary = _leftLine(s);
    if (summary.isNotEmpty) parts.add(summary);

    // A doubtful value that conflicts with an earlier one -> "yes" keeps it.
    final conflict = report.doubtful.where((c) => c.previous != null).toList();
    if (conflict.isNotEmpty) {
      _pending = _PendingKind.yesNo;
      _onYes = () async {
        for (final c in conflict) {
          s.confirm(c.field.key);
        }
        return AgentReply('Kept the new value. ${_leftLine(s)}'.trim(), review: _review(s));
      };
      _onNo = () async {
        for (final c in conflict) {
          s.set(c.field.key, FieldState(value: c.previous!, status: FieldStatus.filled, source: FieldSource.voice));
        }
        return AgentReply('Restored the earlier value. ${_leftLine(s)}'.trim(), review: _review(s));
      };
    }
    return AgentReply(parts.join(' '), review: _review(s), suggestions: _formSuggestions(s));
  }

  String _leftLine(FormSession s) {
    final missing = s.missingRequired;
    final nonMedia = missing.where((f) => f.type != FieldType.media).toList();
    if (nonMedia.isNotEmpty) {
      final names = nonMedia.map((f) => _p.label(f.key, f.label)).toList();
      return '${_p.t('left', {'list': Prompts.join(names)})} Say it now, or fill it on screen.';
    }
    if (missing.isNotEmpty) return _p.t('photos');
    if (s.doubtful.isNotEmpty) return 'Once the highlighted fields are checked, say submit.';
    return _p.t('all_done');
  }

  List<String> _formSuggestions(FormSession s) {
    final out = <String>[];
    final m = s.missingRequired.where((f) => f.type != FieldType.media).toList();
    if (m.isNotEmpty) out.add('${m.first.label} …');
    if (s.doubtful.isNotEmpty) out.add('Change ${s.doubtful.first.label.toLowerCase()} to …');
    out.add("What's left?");
    if (s.canSubmit) out.add('Submit');
    return out;
  }

  FillReview _review(FormSession s) => FillReview(
        formTitle: s.schema.title,
        filled: [
          for (final f in s.filled)
            if (!f.autoGenerated && f.type != FieldType.unit && f.type != FieldType.isd) MapEntry(f.label, s.value(f.key)),
        ],
        doubtful: [
          for (final f in s.doubtful)
            (label: f.label, value: s.value(f.key), note: s[f.key].note ?? 'please confirm'),
        ],
        missing: s.missingRequired.where((f) => f.type != FieldType.media).map((f) => f.label).toList(),
        mediaNeeded: s.missingRequired.where((f) => f.type == FieldType.media).map((f) => f.label).toList(),
      );

  AgentReply _summary(FormSession s, {bool onlyLeft = false}) {
    final r = _review(s);
    final parts = <String>[];
    if (r.missing.isEmpty && r.doubtful.isEmpty && r.mediaNeeded.isEmpty) {
      parts.add(_p.t('all_done'));
    } else {
      if (r.missing.isNotEmpty) parts.add('Required and empty: ${Prompts.join(r.missing)}.');
      if (r.doubtful.isNotEmpty) parts.add('To check: ${Prompts.join(r.doubtful.map((d) => d.label).toList())}.');
      if (r.mediaNeeded.isNotEmpty) parts.add('${Prompts.join(r.mediaNeeded)} must be done on screen.');
    }
    final opt = s.missingOptional.length;
    if (opt > 0) parts.add('$opt optional fields are empty; fill them if you have the details.');
    return AgentReply(parts.join(' '), review: r, suggestions: _formSuggestions(s));
  }

  AgentReply _readBack(FormSession s) {
    final r = _review(s);
    if (r.filled.isEmpty && r.doubtful.isEmpty) return AgentReply('Nothing is filled yet.', review: r);
    final items = [
      ...r.filled.map((e) => '${e.key}, ${Prompts.speakDigits(e.value)}'),
      ...r.doubtful.map((d) => '${d.label}, ${Prompts.speakDigits(d.value)}, to check'),
    ];
    return AgentReply('${items.join('. ')}.', review: r, suggestions: _formSuggestions(s));
  }

  Future<AgentReply> _submit() async {
    final h = app.topScreen;
    final s = h?.form;
    if (h == null || s == null || h.submit == null) return AgentReply('There is nothing to submit on this screen.');
    final missing = s.missingRequired;
    if (missing.isNotEmpty || s.doubtful.isNotEmpty) {
      return AgentReply("I can't submit yet. ${_leftLine(s)}", review: _review(s), suggestions: _formSuggestions(s));
    }
    return _ask('${_p.t('confirm_submit')} ${_shortRecap(s)}', () async {
      final err = await h.submit!();
      if (err != null) return AgentReply(err, review: _review(s));
      return AgentReply(_p.t('submitted'), listenAfter: false);
    }, onNo: () async => AgentReply('Okay, not submitted. Tell me what to change.'), suggestions: const ['Yes, submit', 'No']);
  }

  String _shortRecap(FormSession s) {
    final keys = ['farmerName', 'mobile', 'belongsTo', 'declaredArea', 'affectedArea', 'harvestLoss', 'project'];
    final bits = <String>[];
    for (final k in keys) {
      final f = s.schema.field(k);
      if (f != null && !s[k].isEmpty) bits.add('${f.label} ${Prompts.speakDigits(s.value(k))}');
    }
    return bits.isEmpty ? '' : '${bits.take(3).join(', ')}.';
  }

  AgentReply _clearField(String phrase) {
    final s = app.activeForm!;
    final b = Fuzzy.best(phrase, s.schema.fields.where((f) => f.voiceFillable), (FieldSpec f) => f.label);
    if (b == null || b.value < 0.6) return AgentReply('Which field should I clear?');
    s.clear(b.key.key);
    return AgentReply('Cleared ${b.key.label}.', review: _review(s));
  }

  // ============================================================ questions
  AgentReply _count(Intent i) {
    final e = i['entity']!;
    final list = i['list'] == 'true';
    switch (e) {
      case 'farmers':
        final f = app.repo.farmers;
        if (list) {
          app.goTab('farmers');
          return AgentReply('You have ${f.length} farmers, newest first: ${Prompts.join(f.take(3).map((x) => x.name).toList())} and ${f.length - 3} more.');
        }
        return AgentReply('You have ${f.length} farmers.', suggestions: const ['Add a new farmer', 'Open farmers']);
      case 'assets' || 'plots':
        final a = app.repo.assets;
        final total = a.fold<double>(0, (s, x) => s + x.declaredArea);
        if (list) app.goTab('assets');
        return AgentReply('You have ${a.length} assets covering ${total.toStringAsFixed(0)} declared acres.'
            '${list ? ' Newest: ${Prompts.join(a.take(3).map((x) => x.caName).toList())}.' : ''}');
      case 'tasks':
        final n = app.repo.assets.fold<int>(0, (s, x) => s + x.tasks.length);
        return AgentReply('There are $n open tasks across ${app.repo.taskPlans.length} task plans.');
      case 'alerts':
        final n = app.repo.assets.fold<int>(0, (s, x) => s + x.alerts.length);
        return AgentReply(n == 0 ? 'There are no alerts. All plots are pest and disease free.' : 'There are $n alerts.');
      case 'projects':
        return AgentReply('There are ${app.repo.projects.length} projects: ${Prompts.join(app.repo.projects.take(3).toList())}.');
    }
    return _notUnderstood(e);
  }

  Future<AgentReply> _assetField(String field, String? q, String text) async {
    final a = _resolveAsset(q, text);
    if (a == null) {
      return _choose('Which plot?', _assetChoices(app.repo.assets.take(4).toList(), (x) => _assetField(field, x.name, '')));
    }
    switch (field) {
      case 'owner':
        return AgentReply('${a.caName} is owned by ${a.farmer}.');
      case 'soil':
        return AgentReply(a.soilType.isEmpty ? 'Soil type is not entered for ${a.caName}.' : 'Soil type of ${a.caName} is ${a.soilType}.');
      case 'irrigation':
        return AgentReply(a.irrigationType.isEmpty ? 'Irrigation type is not entered for ${a.caName}.' : '${a.caName} uses ${a.irrigationType} irrigation.');
      case 'area':
        final audited = a.auditedArea != null ? ' Audited area is ${formatAcre(a.auditedArea!).replaceAll('acre', 'acres')}.' : ' It has not been audited yet.';
        return AgentReply('Declared area of ${a.caName} is ${formatAcre(a.declaredArea).replaceAll('acre', 'acres')}.$audited');
      case 'crop':
        return AgentReply('${a.caName} has ${a.crop}, variety ${a.cropVariety}.');
      case 'location':
        return AgentReply('${a.caName} is at ${a.location}. Say "direction" on the plot page for navigation.');
      case 'sowing':
        if (a.sowingDate != null) return AgentReply('${a.caName} was sown on ${SpokenDateParser.format(a.sowingDate!)}.');
        return _ask('The sowing date of ${a.caName} is not entered yet. It takes less than a minute. Do you want to enter it now?', () async => _awaitDate(a), onNo: () async => AgentReply('Okay. You can tap Enter Date Of Sowing on the plot page later.'));
    }
    return _notUnderstood(field);
  }

  /// One-shot follow-up: the next utterance is parsed as the sowing date.
  AgentReply _awaitDate(Asset a) {
    _pending = _PendingKind.choice;
    choices = [];
    final today = _clock();
    final list = [
      for (final d in [0, 1, 2]) today.subtract(Duration(days: d)),
    ];
    final opts = [
      for (final d in list)
        Choice(SpokenDateParser.format(d), d == list.first ? 'Today' : (d == list[1] ? 'Yesterday' : ''), () async {
          a.sowingDate = d;
          app.toast('Sowing date saved for ${a.caName}');
          return AgentReply('Saved sowing date ${SpokenDateParser.format(d)} for ${a.caName}.');
        }),
    ];
    final reply = _choose('When was it sown? Say a date like 5 December, or pick one.', opts);
    _freeform = (t) {
      final d = SpokenDateParser.parse(TextNormalizer.normalize(t), now: today);
      if (d == null) return null;
      a.sowingDate = d.date;
      app.toast('Sowing date saved for ${a.caName}');
      return Future.value(AgentReply('Saved sowing date ${SpokenDateParser.format(d.date)} for ${a.caName}.'));
    };
    return reply;
  }

  Future<AgentReply> _intelligence(String kind, String? q, String text) async {
    final a = _resolveAsset(q, text);
    if (a == null) {
      return _choose('For which plot?', _assetChoices(app.repo.assets.take(4).toList(), (x) => _intelligence(kind, x.name, '')));
    }
    final intel = await app.intelligence.forAsset(a);
    switch (kind) {
      case 'weather':
        final rain = intel.rainfallNext7DaysMm != null ? ' About ${intel.rainfallNext7DaysMm!.toStringAsFixed(0)} millimetres of rain is expected this week.' : '';
        return AgentReply('At ${a.caName} it is ${intel.temperatureC.toStringAsFixed(1)} degrees and ${intel.condition.toLowerCase()}'
            '${intel.humidityPct != null ? ', humidity ${intel.humidityPct!.toStringAsFixed(0)} percent' : ''}.$rain',
            suggestions: const ['Any advisory?', "What's the crop health?"]);
      case 'cropHealth':
        if (intel.cropHealthStatus == null) {
          return AgentReply('Crop health: no data available yet for ${a.caName}. Satellite readings appear once the plot boundary is audited and the crop is a few weeks old.',
              suggestions: const ['Weather', 'Any advisory?']);
        }
        return AgentReply('Crop health of ${a.caName} is ${intel.cropHealthStatus}, NDVI ${intel.ndvi!.toStringAsFixed(2)}, and ${intel.cropHealthTrend}.');
      case 'yield':
        if (intel.expectedYieldKgPerAcre == null) return AgentReply('Yield and growth: no data found yet for ${a.caName}.');
        return AgentReply('${a.caName} is at ${intel.growthStage}. Expected yield is about ${intel.expectedYieldKgPerAcre!.toStringAsFixed(0)} kilograms per acre.');
      case 'advisory':
        return AgentReply(intel.weatherAdvisory == null ? 'There is no advisory for ${a.caName} right now.' : 'Advisory for ${a.caName}: ${intel.weatherAdvisory}');
    }
    return _notUnderstood(kind);
  }

  AgentReply _farmer(String name) {
    final hits = _rankFarmers(name);
    if (hits.isEmpty || hits.first.value < 0.7) return AgentReply(_p.t('no_match', {'query': name}));
    final f = hits.first.key;
    app.goTab('farmers');
    app.setFarmerQuery(f.name);
    final phone = f.mobile.isEmpty ? '' : ' Mobile ${Prompts.speakDigits(f.mobile)}.';
    return AgentReply('${f.name}, code ${f.code}. ${f.assets} assets, ${f.projects} projects, ${f.forms} forms.$phone Address: ${f.address}.');
  }

  // ============================================================ language
  AgentReply _offerLanguage(LanguageInfo? detected) {
    suggestedLanguage = detected;
    showLanguagePicker = true;
    _pending = _PendingKind.language;
    _onYes = () async {
      if (detected == null) return AgentReply('Pick a language from the list.', listenAfter: false);
      return downloadAndSwitch(detected);
    };
    _onNo = () async {
      showLanguagePicker = false;
      return AgentReply('Okay, let’s continue in English.');
    };
    notifyListeners();
    final speech = detected != null
        ? Prompts.english['pack_offer']!.replaceAll('{language}', detected.name)
        : Prompts.english['lang_trouble']!;
    return AgentReply(speech, listenAfter: false);
  }

  /// Called from the language picker or a "yes" to the offer.
  Future<AgentReply> downloadAndSwitch(LanguageInfo lang) async {
    showLanguagePicker = true;
    suggestedLanguage = lang;
    phase = AgentPhase.downloading;
    notifyListeners();
    final ok = await languages.download(lang);
    if (!ok) {
      phase = AgentPhase.idle;
      notifyListeners();
      return AgentReply('The ${lang.name} pack could not be downloaded. Check your internet and try again.', listenAfter: false);
    }
    languages.activate(lang);
    showLanguagePicker = false;
    phase = AgentPhase.idle;
    notifyListeners();
    return AgentReply(_p.t('pack_ready', {'language': lang.nativeName}));
  }

  Future<void> pickLanguage(LanguageInfo lang) async {
    _clearPending();
    if (lang.bundled || languages.isInstalled(lang)) {
      languages.activate(lang);
      showLanguagePicker = false;
      await _say(AgentReply(_p.t('greeting_return')));
      return;
    }
    await _say(await downloadAndSwitch(lang));
  }

  void dismissLanguagePicker() {
    showLanguagePicker = false;
    _clearPending();
    notifyListeners();
  }

  // ============================================================ entities
  List<MapEntry<Asset, double>> _rankAssets(String q) {
    final r = app.repo.assets.map((a) {
      final s = [Fuzzy.score(q, a.name), Fuzzy.score(q, a.caName), Fuzzy.score(q, a.cropVariety) * 0.85]
          .reduce((x, y) => x > y ? x : y);
      return MapEntry(a, s);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return r;
  }

  List<MapEntry<Farmer, double>> _rankFarmers(String q) => Fuzzy.rank(q, app.repo.farmers, (Farmer f) => f.name);

  /// Asset named in the slot, mentioned anywhere in the sentence, or the
  /// plot currently on screen ("this plot").
  Asset? _resolveAsset(String? q, String text) {
    if (q != null && !RegExp(r'^(this|the|current|my)( plot| asset| field)?$').hasMatch(q.trim())) {
      final hits = _rankAssets(q);
      if (hits.isNotEmpty && hits.first.value >= 0.75) return hits.first.key;
    }
    final clean = ' ${Fuzzy.clean(text)} ';
    final mentioned = app.repo.assets.where((a) => clean.contains(' ${Fuzzy.clean(a.name)} ')).toList()
      ..sort((a, b) => b.name.length.compareTo(a.name.length));
    if (mentioned.isNotEmpty) return mentioned.first;
    return app.currentAsset;
  }

  List<Choice> _assetChoices(List<Asset> list, Future<AgentReply> Function(Asset) onPick) => [
        for (final a in list) Choice(a.caName, '${a.cropVariety} · ${a.farmer}', () => onPick(a)),
      ];

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }
}
