import 'dart:convert';
import 'dart:io';

import 'package:cropin_grow_voice/voice/language/hinglish.dart';
import 'package:cropin_grow_voice/voice/language/language_pack.dart';
import 'package:cropin_grow_voice/voice/language/language_pack_manager.dart';
import 'package:cropin_grow_voice/voice/language/languages.dart';
import 'package:cropin_grow_voice/voice/nlu/intent.dart';
import 'package:cropin_grow_voice/voice/nlu/intent_parser.dart';
import 'package:flutter_test/flutter_test.dart';

LanguagePack pack(String code) => LanguagePack.decode(File('language_packs/$code.json').readAsStringSync());

class FileDownloader implements PackDownloader {
  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) async {
    onProgress(0.5);
    onProgress(1);
    return File('language_packs/${lang.code}.json').readAsStringSync();
  }
}

void main() {
  group('Hinglish', () {
    final parser = IntentParser();
    IntentType type(String s) => parser.parse(Hinglish.toEnglish(s)).type;

    test('detected from one strong word or two weak ones, not from English', () {
      expect(Hinglish.detect('assets kholo'), isTrue);
      expect(Hinglish.detect('farmer ka naam ramesh hai'), isTrue);
      expect(Hinglish.detect('open the assets page'), isFalse);
      expect(Hinglish.detect('farmer name Kaveri'), isFalse);
    });
    test('verb-final commands become English commands, clause by clause', () {
      expect(Hinglish.toEnglish('assets page kholo aur begur plot 4 search karo'), 'open assets page and search begur plot 4');
      expect(Hinglish.toEnglish('naya farmer add karo'), 'add new farmer');
      expect(type('naya kisan jodo'), IntentType.addFarmer);
      expect(type('alerts dikhao'), IntentType.navigate);
      expect(type('kitne farmers hain'), IntentType.countQuery);
    });
    test('form details keep the values', () {
      expect(Hinglish.toEnglish('farmer ka naam Ramesh Gowda hai, mobile 9845012345, gaon begur'),
          'farmer name ramesh gowda, mobile 9845012345, village begur');
    });
    test('the Hindi pack understands Hinglish and Devanagari loanwords', () {
      final hi = pack('hi');
      expect(hi.toEnglish('naya farmer add karo'), 'add new farmer');
      expect(hi.toEnglish('नया फार्मर ऐड करो'), 'add new farmer');
      expect(hi.toEnglish('एसेट्स ओपन करो'), 'open assets');
    });
  });

  test('ships English only; 8 Indian + 3 international packs on demand', () {
    expect(Languages.all.where((l) => l.bundled).map((l) => l.code), ['en']);
    expect(Languages.all.where((l) => l.region == LanguageRegion.indian).map((l) => l.code),
        containsAll(['hi', 'ta', 'te', 'kn', 'ml', 'pa', 'bn', 'gu']));
    expect(Languages.all.where((l) => l.region == LanguageRegion.international).map((l) => l.code),
        containsAll(['es', 'fr', 'de']));
  });

  test('every pack is valid and translates every prompt key', () {
    const required = ['greeting_first', 'greeting_return', 'not_understood', 'filled', 'check', 'left', 'confirm_submit', 'submitted', 'pack_ready'];
    for (final l in Languages.all.where((l) => !l.bundled)) {
      final j = jsonDecode(File('language_packs/${l.code}.json').readAsStringSync()) as Map;
      final p = LanguagePack.fromJson(j.cast());
      expect(p.lexicon.length, greaterThan(40), reason: l.code);
      for (final k in required) {
        expect(p.prompts[k], isNotNull, reason: '${l.code} missing $k');
      }
    }
  });

  test('detects an unsupported language from script or giveaway words', () {
    expect(Languages.detectForeign('किसान जोड़ो')!.code, 'hi');
    expect(Languages.detectForeign('ರೈತ ಸೇರಿಸು')!.code, 'kn');
    expect(Languages.detectForeign('விவசாயி சேர்')!.code, 'ta');
    expect(Languages.detectForeign('kisan ka naam kya hai')!.code, 'hi');
    expect(Languages.detectForeign('quiero abrir las parcelas por favor')!.code, 'es');
    expect(Languages.detectForeign('open assets and search begur plot 4'), isNull);
  });

  group('lexicon bridge feeds the English NLU', () {
    final parser = IntentParser();
    test('Hindi verb-final command', () {
      final t = pack('hi').toEnglish('किसान जोड़ो');
      expect(parser.parse(t).type, IntentType.addFarmer);
    });
    test('Hindi navigation', () {
      final t = pack('hi').toEnglish('एसेट्स खोलो');
      expect(parser.parse(t).slots['screen'], 'assets');
    });
    test('Kannada form values keep native names', () {
      final t = pack('kn').toEnglish('ರೈತ ಹೆಸರು ರಮೇಶ್ ಮೊಬೈಲ್ ಸಂಖ್ಯೆ ೯೮೪೫೦೧೨೩೪೫');
      expect(t, contains('name'));
      expect(t, contains('mobile number'));
      expect(t, contains('9845012345'));
    });
    test('Spanish', () {
      final t = pack('es').toEnglish('abrir parcelas');
      expect(parser.parse(t).slots['screen'], 'assets');
      expect(parser.parse(pack('es').toEnglish('cuántos agricultores')).type, IntentType.countQuery);
    });
    test('French and German', () {
      expect(parser.parse(pack('fr').toEnglish('ouvrir les tâches')).slots['screen'], 'tasks');
      expect(parser.parse(pack('de').toEnglish('wie viele landwirte')).type, IntentType.countQuery);
    });
  });

  test('download, progress and activation', () async {
    final m = LanguagePackManager(downloader: FileDownloader());
    final hi = Languages.byCode('hi');
    final progress = <double>[];
    m.addListener(() => progress.add(m.progress(hi)));
    expect(m.state(hi), PackState.notInstalled);
    expect(await m.download(hi), isTrue);
    expect(m.state(hi), PackState.installed);
    expect(progress, contains(1.0));
    m.activate(hi);
    expect(m.active.localeId, 'hi_IN');
    expect(m.toEnglish('रिपोर्ट खोलो'), 'open reports');
  });

  test('a downloaded pack is saved and comes back after a restart', () async {
    final dir = await Directory.systemTemp.createTemp('packs');
    addTearDown(() => dir.delete(recursive: true));
    final store = PackStore(() async => dir);
    final ta = Languages.byCode('ta');
    final first = LanguagePackManager(downloader: FileDownloader(), packStore: store);
    expect(await first.download(ta), isTrue);

    // New app start: nothing downloaded, the pack is read from the phone.
    final second = LanguagePackManager(downloader: _NoNetwork(), packStore: store);
    expect(second.isInstalled(ta), isFalse);
    await second.restoreSaved();
    expect(second.isInstalled(ta), isTrue);
  });

  test('packs are fetched from GitHub by default', () {
    expect(defaultPackBaseUrl, startsWith('https://raw.githubusercontent.com/'));
    expect(LanguagePackManager().downloader, isA<HttpPackDownloader>());
  });
}

class _NoNetwork implements PackDownloader {
  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) => throw const SocketException('offline');
}
