import 'dart:io';

import 'package:cropin_grow_voice/app.dart';
import 'package:cropin_grow_voice/app/app_state.dart';
import 'package:cropin_grow_voice/data/models.dart';
import 'package:cropin_grow_voice/forms/form_session.dart';
import 'package:cropin_grow_voice/screens/add_farmer_screen.dart';
import 'package:cropin_grow_voice/screens/asset_details_screen.dart';
import 'package:cropin_grow_voice/screens/raise_alert_screen.dart';
import 'package:cropin_grow_voice/voice/agent/voice_agent.dart';
import 'package:cropin_grow_voice/voice/language/language_pack_manager.dart';
import 'package:cropin_grow_voice/voice/language/languages.dart';
import 'package:cropin_grow_voice/voice/speech/speech_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FileDownloader implements PackDownloader {
  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) async {
    onProgress(1);
    return File('language_packs/${lang.code}.json').readAsStringSync();
  }
}

void main() {
  late AppState app;
  late VoiceAgent agent;
  late SilentSpeaker speaker;

  Future<void> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2316);
    tester.view.devicePixelRatio = 2.75;
    app = AppState();
    speaker = SilentSpeaker();
    agent = VoiceAgent(
      app: app,
      engine: ManualSpeechEngine(),
      speaker: speaker,
      languages: LanguagePackManager(downloader: FileDownloader()),
      clock: () => DateTime(2026, 12, 8, 14, 10),
    );
    await tester.pumpWidget(CropinGrowApp(app: app, agent: agent));
    await tester.pumpAndSettle();
  }

  Future<AgentReply> say(WidgetTester tester, String text, {double confidence = 0.92}) async {
    final f = agent.handle(text, confidence);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final r = await f;
    await tester.pumpAndSettle();
    return r;
  }

  Future<void> finish(WidgetTester tester) async {
    await agent.close();
    await tester.pumpAndSettle();
    addTearDown(tester.view.reset);
  }

  testWidgets('floating mic opens the assistant; hold the mic to talk, let go to send', (tester) async {
    await boot(tester);
    final engine = ManualSpeechEngine();
    agent = VoiceAgent(
      app: app,
      engine: engine,
      speaker: speaker,
      languages: LanguagePackManager(downloader: FileDownloader()),
      clock: () => DateTime(2026, 12, 8, 14, 10),
    );
    await tester.pumpWidget(CropinGrowApp(app: app, agent: agent));
    await tester.pumpAndSettle();
    // Not in the top bar any more.
    expect(find.byKey(const Key('mic_action')), findsNothing);
    await tester.tap(find.byKey(const Key('voice_bubble')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('voice_panel')), findsOneWidget);
    expect(agent.messages.first.text, startsWith('Good afternoon!'));
    // Nothing is recorded until the mic is held.
    expect(agent.phase, AgentPhase.idle);
    expect(find.text('Hold the mic and speak'), findsOneWidget);

    final hold = await tester.startGesture(tester.getCenter(find.byKey(const Key('voice_mic'))));
    await tester.pump(const Duration(milliseconds: 50));
    expect(agent.phase, AgentPhase.listening);
    engine.emitPartial('how many farmers');
    await tester.pump(const Duration(seconds: 4)); // a long pause while holding
    expect(agent.phase, AgentPhase.listening, reason: 'holding = still talking, whatever the pause');
    engine.emitPartial('how many farmers do I have');
    await tester.pump(const Duration(milliseconds: 600));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 1300)); // grace for the last words
    await tester.pumpAndSettle();
    expect(agent.messages.where((m) => m.from == MessageFrom.user).last.text, 'how many farmers do I have');
    expect(speaker.spoken.last, 'You have 52 farmers.');
    // After replying it does not listen on its own (it would hear itself).
    expect(agent.phase, AgentPhase.idle);

    // A quick tap explains instead of sending nothing.
    final tap = await tester.startGesture(tester.getCenter(find.byKey(const Key('voice_mic'))));
    await tester.pump(const Duration(milliseconds: 80));
    await tap.up();
    await tester.pumpAndSettle();
    expect(find.text('Keep holding the mic while you speak'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('round 3: phone recogniser stops mid-sentence while the mic is held; nothing is lost', (tester) async {
    await boot(tester);
    final engine = ManualSpeechEngine();
    agent = VoiceAgent(
      app: app,
      engine: engine,
      speaker: speaker,
      languages: LanguagePackManager(downloader: FileDownloader()),
      clock: () => DateTime(2026, 12, 8, 14, 10),
    );
    await tester.pumpWidget(CropinGrowApp(app: app, agent: agent));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voice_bubble')));
    await tester.pumpAndSettle();

    final hold = await tester.startGesture(tester.getCenter(find.byKey(const Key('voice_mic'))));
    await tester.pump(const Duration(milliseconds: 50));
    engine.emitFinal("let's add in farmer his name is Prakash Srivastav");
    engine.emitStopped('done'); // Android ends its session on a pause
    await tester.pump(const Duration(seconds: 2));
    expect(agent.phase, AgentPhase.listening, reason: 'still held, so keep recording');
    engine.emitFinal('his mobile number is 6306711604 his age is 40');
    await tester.pump(const Duration(milliseconds: 300));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(agent.messages.where((m) => m.from == MessageFrom.user).last.text,
        "let's add in farmer his name is Prakash Srivastav his mobile number is 6306711604 his age is 40");
    final s = app.activeForm!;
    expect(s.value('farmerName'), 'Prakash Srivastav');
    expect(s.value('mobile'), '6306711604');
    expect(s.value('dob'), '01/01/1986');
    await finish(tester);
  });

  testWidgets('tasks: today, all, scheduled and unscheduled on a plot', (tester) async {
    await boot(tester);
    var r = await say(tester, 'list out all the task that I have to do today');
    expect(r.speech, startsWith('Today you have 6 tasks:'));
    expect(r.speech, contains('Irrigation and Top dressing - Urea on begur plot 4'));
    expect(r.speech, contains('Also 2 overdue'));
    expect(app.tab, 3, reason: 'Tasks page opens');

    r = await say(tester, 'list out all the tasks');
    expect(r.speech, contains('scheduled tasks: 2 overdue, 6 due today and 7 coming up'));
    expect(r.speech, contains('unscheduled tasks, which you can fill any time'));

    r = await say(tester, 'what do I have to do today?');
    expect(r.speech, startsWith('Today you have'));

    r = await say(tester, 'show me the unscheduled tasks on begur plot 4');
    expect(r.speech, contains('mobile test epa'));
    expect(r.speech, isNot(contains('Weeding')));

    r = await say(tester, 'scheduled tasks for begur plot 4');
    expect(r.speech, contains('begur plot 4/CA-1 has 4 scheduled tasks'));
    expect(r.speech, contains('Weeding, overdue since'));
    expect(r.speech, contains('Irrigation, due today'));

    r = await say(tester, 'what tasks are on raichur cotton 1');
    expect(r.speech, contains('Bollworm scouting'));
    expect(r.speech, contains('Pest scouting'));

    r = await say(tester, 'any overdue tasks?');
    expect(r.speech, startsWith('2 tasks overdue'));
    await finish(tester);
  });

  testWidgets('raise an alert fully by voice: plot by name, type by position, every field', (tester) async {
    await boot(tester);
    var r = await say(tester, "let's raise an alert");
    expect(r.speech, startsWith('Which plot'));
    r = await say(tester, 'Begur plot 3');
    expect(r.speech, contains('Which alert type? 1, NO FA. 2, brocli alert. 3, Test Alert new.'));
    r = await say(tester, 'the final one');
    expect(app.route, 'raise_alert');
    expect(r.speech, contains('Raising Test Alert new (Compliance) on begur plot 3/CA-1.'));
    expect(r.speech, contains('Description: none given. Symptoms: none given. Advice: test.'));
    expect(r.speech, endsWith('What is the affected area, in acres? (1 more required field after this.)'));
    final s = app.activeForm!;
    r = await say(tester, '2');
    expect(s.value('affectedArea'), '2');
    expect(r.speech, contains('What is the harvest loss, in percent?'));
    r = await say(tester, '10');
    expect(s.value('harvestLoss'), '10');
    expect(r.speech, contains('Any comments? Say them, or say skip.'));
    r = await say(tester, 'leaves are turning yellow near the bund');
    expect(s.value('comments').toLowerCase(), contains('leaves are turning yellow'));
    expect(r.speech, contains('Tap Take Photos'));
    s.markAttached('photos');
    r = await say(tester, 'save');
    expect(r.speech, contains('Affected Area (acre) 2'));
    await say(tester, 'yes');
    expect(app.repo.assets.firstWhere((a) => a.name == 'begur plot 3').alerts, hasLength(1));
    await finish(tester);
  });

  testWidgets('list choices by voice: names, numbers, "last", and skip optional', (tester) async {
    await boot(tester);
    var r = await say(tester, 'raise NO FA on begur plot 3');
    expect(app.route, 'raise_alert');
    expect(r.speech, contains('Raising NO FA (Disease) on begur plot 3/CA-1.'));
    r = await say(tester, 'affected area 1.5 acre and harvest loss 5 percent');
    expect(r.speech, contains('Any comments?'));
    r = await say(tester, 'skip');
    expect(r.speech, startsWith('Okay, skipped Comments.'));
    app.back();
    await tester.pumpAndSettle();
    await agent.close();
    await tester.pumpAndSettle();

    for (final pick in ['number 2', 'second one', 'the second option', 'brocli alert', 'go with the last one', 'test alert new', '3']) {
      await say(tester, 'raise an alert on begur plot 4');
      final r2 = await say(tester, pick);
      expect(app.route, 'raise_alert', reason: pick);
      expect(r2.speech, startsWith('Raising'), reason: pick);
      app.back();
      await tester.pumpAndSettle();
      app.back();
      await tester.pumpAndSettle();
      await agent.close();
      await tester.pumpAndSettle();
    }
    r = await say(tester, 'raise an alert on begur plot 4');
    r = await say(tester, 'something unrelated');
    expect(r.speech, startsWith('I heard "something unrelated", which isn\'t an alert type.'));
    await finish(tester);
  });

  testWidgets('natural ways of asking work', (tester) async {
    await boot(tester);
    for (final p in [
      "Okay. Let's add a farmer.",
      'Hey, can you add a farmer please?',
      "I'd like to add a farmer",
      'start adding a farmer',
    ]) {
      await say(tester, p);
      expect(app.route, 'add_farmer', reason: p);
      app.back();
      await tester.pumpAndSettle();
      await agent.close();
      await tester.pumpAndSettle();
    }
    final r = await say(tester, "let's add a farmer in this");
    expect(r.speech, startsWith('Opened Add Farmer.'));
    expect(r.speech, contains("What is the farmer's name?"));
    await finish(tester);
  });

  testWidgets("let's raise an alert, then name any plot", (tester) async {
    await boot(tester);
    var r = await say(tester, "Let's raise an alert.");
    expect(r.speech, startsWith('Which plot is the alert for?'));
    r = await say(tester, 'mandya paddy 1');
    expect(app.route, 'select_alert_type');
    expect(r.speech, contains('mandya paddy 1/CA-1'));
    r = await say(tester, 'NO FA');
    expect(app.route, 'raise_alert');
    await finish(tester);
  });

  testWidgets('round 3: misheard raise with a CA suffix, misheard add', (tester) async {
    await boot(tester);
    var r = await say(tester, 'race an alert for Begur plot 4 CA 1');
    expect(app.route, 'select_alert_type', reason: r.speech);
    expect(r.speech, contains('begur plot 4/CA-1'));
    await agent.close();
    await tester.pumpAndSettle();
    for (final p in ['rays an alert for begur plot 3', 'rise an alert', 'raised an alert on begur plot 4/ca-1']) {
      r = await say(tester, p);
      expect(r.speech, anyOf(startsWith('Which plot'), contains('Which alert type')), reason: '$p -> ${r.speech}');
      await agent.close();
      await tester.pumpAndSettle();
    }
    r = await say(tester, 'at a farmer');
    expect(find.byType(AddFarmerScreen), findsOneWidget, reason: r.speech);
    await agent.close();
    await tester.pumpAndSettle();
    app.popToShell();
    await tester.pumpAndSettle();
    r = await say(tester, 'add an acid');
    expect(app.route, contains('asset'), reason: r.speech);
    await finish(tester);
  });

  testWidgets('round 3: one long farmer sentence with name, mobile and age', (tester) async {
    await boot(tester);
    final r = await say(tester,
        "let's add in farmer. His name is Prakash Srivastav. His mobile number is 6306711604. His age is 40");
    expect(find.byType(AddFarmerScreen), findsOneWidget, reason: r.speech);
    final s = app.activeForm!;
    expect(s.value('farmerName'), 'Prakash Srivastav', reason: r.speech);
    expect(s.value('mobile'), '6306711604');
    expect(s.value('dob'), '01/01/1986');
    expect(s['dob'].status, FieldStatus.doubtful);
    final r2 = await say(tester, 'his age is 40');
    expect(r2.speech, isNot(contains('Sorry')));
    await finish(tester);
  });

  testWidgets('pest and disease reports raise an alert', (tester) async {
    await boot(tester);
    for (final p in ['I need to report a pest problem', 'report disease on mandya paddy 1', 'new alert']) {
      final r = await say(tester, p);
      expect(r.speech, anyOf(startsWith('Which plot'), contains('Which alert type')), reason: p);
      await agent.close();
      await tester.pumpAndSettle();
    }
    await finish(tester);
  });

  testWidgets('open assets and search, then open the plot', (tester) async {
    await boot(tester);
    final r = await say(tester, 'open the assets page and search for begur plot 4');
    expect(app.tab, 2);
    expect(app.assetQuery, 'begur plot 4');
    expect(r.speech, contains('Shall I open it?'));
    await say(tester, 'yes');
    expect(find.byType(AssetDetailsScreen), findsOneWidget);
    expect(find.text('begur plot 4/CA-1'), findsWidgets);
    await finish(tester);
  });

  testWidgets('ambiguous name gives numbered choices', (tester) async {
    await boot(tester);
    final r = await say(tester, 'open begur plot');
    expect(r.choices, isNotNull);
    expect(r.choices!.length, greaterThanOrEqualTo(2));
    await say(tester, 'the second one');
    expect(find.byType(AssetDetailsScreen), findsOneWidget);
    await finish(tester);
  });

  testWidgets('add farmer by voice: filled, doubtful, left, repeat, submit', (tester) async {
    await boot(tester);
    await say(tester, 'add a new farmer');
    expect(find.byType(AddFarmerScreen), findsOneWidget);
    final s = app.activeForm!;

    var r = await say(tester,
        'farmer name ramesh gowda umm mobile number nine eight four five zero one two three four five project gopal farm broccoli');
    expect(s.value('farmerName'), 'Ramesh Gowda');
    expect(s.value('mobile'), '9845012345');
    expect(s.value('project'), 'Gopal Farm Broccoli');
    expect(r.speech, contains('Filled'));
    expect(r.speech, contains('What is the address?'));
    expect(r.review!.missing, ['Formatted Address']);
    expect(find.text('Ramesh Gowda'), findsWidgets, reason: 'value shows on the form');

    r = await say(tester, 'village begur', confidence: 0.4);
    expect(s['village'].status, FieldStatus.doubtful);
    expect(r.speech, contains('Please check Village'));

    r = await say(tester, 'name ramesh gowda');
    expect(r.speech, contains('I already have Farmer Name'));

    r = await say(tester, 'submit');
    expect(r.speech, contains("can't submit yet"));

    await say(tester, 'use my current location');
    s.confirm('village');
    r = await say(tester, "what's left");
    expect(r.speech, contains('All required details are filled'));

    r = await say(tester, 'submit');
    expect(r.speech, contains('Shall I submit?'));
    await say(tester, 'yes');
    expect(app.repo.farmers.first.name, 'Ramesh Gowda');
    expect(find.byType(AddFarmerScreen), findsNothing);
    await finish(tester);
  });

  testWidgets('add asset with details in the same breath', (tester) async {
    await boot(tester);
    final r = await say(tester, 'add a new plot owned by gopal kumar 10 acres sandy loam bore well project gopal task demo');
    final s = app.activeForm!;
    expect(s.value('belongsTo'), 'Gopal Kumar');
    expect(s.value('declaredArea'), '10');
    expect(s.value('soilType'), 'Sandy Loam');
    expect(s.value('irrigationType'), 'Bore well');
    expect(s.value('project'), 'Gopal Task Demo');
    expect(r.speech, contains('What is the address?'));
    await finish(tester);
  });

  testWidgets('raise alert end to end', (tester) async {
    await boot(tester);
    var r = await say(tester, 'raise alert test alert new on begur plot 4');
    expect(find.byType(RaiseAlertScreen), findsOneWidget);
    expect(r.speech, contains('Advice: test'));
    r = await say(tester, 'affected area 2 acres harvest loss 10 percent comment leaves turning yellow');
    final s = app.activeForm!;
    expect(s.value('affectedArea'), '2');
    expect(s.value('harvestLoss'), '10');
    expect(s.value('comments'), 'Leaves turning yellow');
    expect(r.speech, contains('Photos have to be taken on screen'));
    s.markAttached('photos');
    r = await say(tester, 'save');
    expect(r.speech, contains('Shall I submit?'));
    await say(tester, 'yes');
    final plot = app.repo.assets.firstWhere((a) => a.name == 'begur plot 4');
    expect(plot.alerts.single.harvestLoss, 10);
    await finish(tester);
  });

  testWidgets('raise alert without a type lists the types', (tester) async {
    await boot(tester);
    app.openAsset(app.repo.assets.first);
    await tester.pumpAndSettle();
    final r = await say(tester, 'raise an alert');
    expect(r.choices!.map((c) => c.label), ['NO FA', 'brocli_alert', 'Test Alert new']);
    await say(tester, 'NO FA');
    expect(find.byType(RaiseAlertScreen), findsOneWidget);
    expect(find.text('NO FA (Disease)'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('questions: counts, intelligence, owner, alerts, sowing date', (tester) async {
    await boot(tester);
    expect((await say(tester, 'how many farmers do I have')).speech, 'You have 52 farmers.');
    expect((await say(tester, "what's the crop health of begur plot 4")).speech, contains('no data available'));
    expect((await say(tester, 'weather at begur plot 4')).speech, contains('29.7 degrees'));
    expect((await say(tester, 'who owns asset 1')).speech, 'asset 1/CA-1 is owned by farmer 1.');
    expect((await say(tester, 'any alerts on begur plot 4')).speech, contains('pest and disease free'));
    await say(tester, 'no');
    final r = await say(tester, 'what is the sowing date of begur plot 4');
    expect(r.speech, contains('not entered yet'));
    await say(tester, 'yes');
    await say(tester, '5 december');
    expect(app.repo.assets.first.sowingDate, DateTime(2026, 12, 5));
    await finish(tester);
  });

  testWidgets('sort, filter and clear', (tester) async {
    await boot(tester);
    await say(tester, 'sort by area max to min');
    expect(app.sort, AssetSort.areaMaxMin);
    expect(app.visibleAssets.first.name, 'asset 1');
    final r = await say(tester, 'show only durum wheat');
    expect(r.speech, 'Showing 3 assets for Durum wheat.');
    await say(tester, 'clear filters');
    expect(app.varietyFilter, isEmpty);
    await finish(tester);
  });

  testWidgets('fill task: select, next, no common task path', (tester) async {
    await boot(tester);
    var r = await say(tester, 'fill task for begur plot 3 and cropin plot 1');
    expect(app.taskSelection, {'begur plot 3/CA-1', 'Cropin plot-1/CA-1'});
    r = await say(tester, 'next');
    expect(r.choices!.map((c) => c.label), containsAll(['mobile test epa', 'Fertilizer application']));
    await say(tester, 'cancel');
    await boot(tester);
    await say(tester, 'fill task for asset 1 and 10to20');
    r = await say(tester, 'next');
    expect(r.speech, contains('No common tasks found'));
    expect(find.text('No Common Task'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('reports: open a bulletin folder', (tester) async {
    await boot(tester);
    final r = await say(tester, 'open boletin meteorologico');
    expect(app.tab, 4);
    expect(app.bulletinPath, ['Boletín meteorológico']);
    expect(r.speech, startsWith('Opened Boletín meteorológico'));
    await finish(tester);
  });

  testWidgets('unknown language -> offer pack -> download -> continue in Hindi', (tester) async {
    await boot(tester);
    var r = await say(tester, 'किसान जोड़ो');
    expect(agent.showLanguagePicker, isTrue);
    expect(agent.suggestedLanguage!.code, 'hi');
    expect(r.speech, contains('Download the Hindi pack'));
    r = await say(tester, 'haan');
    expect(agent.languages.active.code, 'hi');
    expect(r.speech, contains('हिन्दी तैयार है'));
    await say(tester, 'किसान जोड़ो');
    expect(find.byType(AddFarmerScreen), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Hindi recogniser: English words in Hindi script, names romanised', (tester) async {
    await boot(tester);
    await say(tester, 'किसान जोड़ो');
    await say(tester, 'haan');
    await agent.close();
    await tester.pumpAndSettle();
    app.popToShell();
    await tester.pumpAndSettle();
    await say(tester, 'ऐड फार्मर ऐड करना है');
    expect(find.byType(AddFarmerScreen), findsOneWidget);
    final s = app.activeForm!;
    var r = await say(tester, 'फार्मर नेम इज़ गोपाल कुमार हिज़ मोबाइल नंबर इज़ 6306 711 604 उसकी एज 40 ईयर्स है');
    expect(s.value('farmerName'), 'Gopal Kumar', reason: r.speech);
    expect(s.value('mobile'), '6306711604');
    expect(s.value('dob'), '01/01/1986');
    r = await say(tester, 'प्रोजेक्ट गोपाल फार्म ब्रोकली');
    expect(s.value('project'), 'Gopal Farm Broccoli', reason: r.speech);
    await finish(tester);
  });

  testWidgets('recogniser refuses many restarts while held: keeps listening until let go', (tester) async {
    await boot(tester);
    final engine = ManualSpeechEngine();
    agent = VoiceAgent(
      app: app,
      engine: engine,
      speaker: speaker,
      languages: LanguagePackManager(downloader: FileDownloader()),
      clock: () => DateTime(2026, 12, 8, 14, 10),
    );
    await tester.pumpWidget(CropinGrowApp(app: app, agent: agent));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voice_bubble')));
    await tester.pumpAndSettle();
    final hold = await tester.startGesture(tester.getCenter(find.byKey(const Key('voice_mic'))));
    await tester.pump(const Duration(milliseconds: 50));
    engine.emitFinal('add farmer farmer name is Gopal Kumar his mobile number is 6306');
    for (var i = 0; i < 30; i++) {
      engine.emitStopped('error_language_unavailable', permanent: true);
      await tester.pump(const Duration(milliseconds: 1100));
    }
    expect(agent.phase, AgentPhase.listening, reason: 'still held');
    engine.emitFinal('711604');
    await tester.pump(const Duration(milliseconds: 300));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(app.activeForm!.value('mobile'), '6306711604');
    expect(app.activeForm!.value('farmerName'), 'Gopal Kumar');
    await finish(tester);
  });

  testWidgets('Hinglish works without downloading the Hindi pack', (tester) async {
    await boot(tester);
    var r = await say(tester, 'assets page kholo aur begur plot 4 search karo');
    expect(agent.showLanguagePicker, isFalse);
    expect(app.tab, 2);
    expect(app.assetQuery, 'begur plot 4');
    expect(r.speech, contains('Shall I open it?'));
    await say(tester, 'haan');
    expect(find.byType(AssetDetailsScreen), findsOneWidget);
    r = await say(tester, 'iski crop health batao');
    expect(r.speech.toLowerCase(), contains('crop health'));

    await say(tester, 'naya kisan add karo');
    expect(find.byType(AddFarmerScreen), findsOneWidget);
    await say(tester, 'farmer ka naam Ramesh Gowda hai aur mobile 9845012345');
    final s = app.activeForm!;
    expect(s.value('farmerName'), 'Ramesh Gowda');
    expect(s.value('mobile'), '9845012345');
    expect(agent.languages.active.code, 'en');
    await finish(tester);
  });

  testWidgets('not understood twice with poor audio offers another language', (tester) async {
    await boot(tester);
    var r = await say(tester, 'blorp fizz', confidence: 0.3);
    expect(r.speech, startsWith("Sorry, I didn't catch that."));
    r = await say(tester, 'wibble wobble', confidence: 0.3);
    expect(agent.showLanguagePicker, isTrue);
    await finish(tester);
  });
}
