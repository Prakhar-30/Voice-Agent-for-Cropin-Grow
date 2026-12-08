import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../speech/asr_model_store.dart';
import '../speech/asr_models.dart';
import 'hinglish.dart';
import 'language_pack.dart';
import 'languages.dart';

enum PackState { notInstalled, downloading, installed, failed }

/// Where the language packs are hosted: the `language_packs/` folder of the
/// public GitHub repository (default branch). Override with
/// `--dart-define=LANG_PACK_BASE_URL=https://…` to host them elsewhere.
const defaultPackBaseUrl = String.fromEnvironment('LANG_PACK_BASE_URL',
    defaultValue: 'https://raw.githubusercontent.com/Prakhar-30/Voice-Agent-for-Cropin-Grow/HEAD/language_packs');

/// Fetches a pack. Only English ships in the app; the rest come from GitHub.
abstract class PackDownloader {
  /// Emits progress 0..1 and finally completes with the pack JSON.
  Future<String> download(LanguageInfo lang, void Function(double progress) onProgress);
}

class HttpPackDownloader implements PackDownloader {
  HttpPackDownloader(this.baseUrl);
  final String baseUrl;

  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('$baseUrl/${lang.code}.json'));
      final res = await req.close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength;
      final bytes = <int>[];
      await for (final chunk in res) {
        bytes.addAll(chunk);
        if (total > 0) onProgress(bytes.length / total);
      }
      onProgress(1);
      return utf8.decode(bytes);
    } finally {
      client.close();
    }
  }
}

/// Saves downloaded packs on the phone so they keep working offline after
/// a restart.
class PackStore {
  PackStore(this.root);
  final Future<Directory> Function() root;

  Future<File> _file(String code) async => File('${(await root()).path}/packs/$code.json');

  Future<void> save(String code, String json) async {
    final f = await _file(code);
    await f.parent.create(recursive: true);
    await f.writeAsString(json);
  }

  /// Every pack saved so far, as JSON.
  Future<List<String>> loadAll() async {
    final dir = Directory('${(await root()).path}/packs');
    if (!await dir.exists()) return [];
    final out = <String>[];
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.json')) out.add(await e.readAsString());
    }
    return out;
  }
}

/// Keeps track of which packs are installed and which language is active.
class LanguagePackManager extends ChangeNotifier {
  LanguagePackManager({PackDownloader? downloader, this.speechModels, this.packStore})
      : downloader = downloader ?? HttpPackDownloader(defaultPackBaseUrl);

  final PackDownloader downloader;

  /// Where downloaded packs are kept (null in tests and on the web).
  final PackStore? packStore;

  /// Reinstalls the packs downloaded earlier (app start).
  Future<void> restoreSaved() async {
    final store = packStore;
    if (store == null) return;
    for (final json in await store.loadAll()) {
      try {
        install(LanguagePack.decode(json));
      } catch (e) {
        debugPrint('Saved language pack unreadable: $e');
      }
    }
  }

  /// Where on-device speech models are stored. Null (tests, web): packs
  /// carry only words and prompts and the phone's recogniser is used.
  final AsrModelStore? speechModels;
  final Set<String> _offline = {};
  final Map<String, double> _modelProgress = {};
  final Map<String, LanguagePack> _installed = {};
  final Map<String, double> _progress = {};
  final Map<String, PackState> _state = {};
  LanguageInfo _active = Languages.english;

  LanguageInfo get active => _active;
  LanguagePack? get activePack => _installed[_active.code];

  PackState state(LanguageInfo l) =>
      l.bundled ? PackState.installed : (_state[l.code] ?? PackState.notInstalled);
  double progress(LanguageInfo l) => _progress[l.code] ?? 0;
  bool isInstalled(LanguageInfo l) => state(l) == PackState.installed;

  /// Installs a pack from JSON already on disk (app restart) or in tests.
  void install(LanguagePack pack) {
    _installed[pack.info.code] = pack;
    _state[pack.info.code] = PackState.installed;
    notifyListeners();
  }

  /// Offline speech model installed for [lang].
  bool hasOfflineSpeech(LanguageInfo lang) => _offline.contains(lang.code);

  /// 0..1 while an offline model downloads on its own (English), else null.
  double? offlineProgress(LanguageInfo lang) => _modelProgress[lang.code];

  /// Checks which speech models are already on the phone (app start).
  Future<void> refreshOfflineSpeech() async {
    final store = speechModels;
    if (store == null) return;
    for (final m in AsrModels.all) {
      if (await store.isInstalled(m)) _offline.add(m.languageCode);
    }
    notifyListeners();
  }

  /// Downloads only the offline speech model (e.g. for bundled English).
  Future<bool> downloadOfflineSpeech(LanguageInfo lang) async {
    final store = speechModels;
    final spec = AsrModels.forLanguage(lang.code);
    if (store == null || spec == null) return false;
    _modelProgress[lang.code] = 0;
    notifyListeners();
    try {
      await store.install(spec, onProgress: (p) {
        _modelProgress[lang.code] = p;
        notifyListeners();
      });
      _offline.add(lang.code);
      return true;
    } catch (e) {
      debugPrint('Speech model ${spec.name} failed: $e');
      return false;
    } finally {
      _modelProgress.remove(lang.code);
      notifyListeners();
    }
  }

  Future<bool> download(LanguageInfo lang) async {
    if (isInstalled(lang)) return true;
    _state[lang.code] = PackState.downloading;
    _progress[lang.code] = 0;
    notifyListeners();
    // Words and prompts are tiny; the speech model, where one exists, is
    // most of the download, so it gets most of the progress bar.
    final spec = speechModels == null ? null : AsrModels.forLanguage(lang.code);
    final wordsShare = spec == null ? 1.0 : 0.05;
    try {
      final json = await downloader.download(lang, (p) {
        _progress[lang.code] = p * wordsShare;
        notifyListeners();
      });
      final pack = LanguagePack.decode(json);
      try {
        await packStore?.save(lang.code, json);
      } catch (e) {
        debugPrint('Could not save pack ${lang.code}: $e');
      }
      if (spec != null) {
        try {
          await speechModels!.install(spec, onProgress: (p) {
            _progress[lang.code] = wordsShare + p * (1 - wordsShare);
            notifyListeners();
          });
          _offline.add(lang.code);
        } catch (e) {
          // The pack still works with the phone's recogniser.
          debugPrint('Speech model for ${lang.code} failed, using the phone recogniser: $e');
        }
      }
      install(pack);
      return true;
    } catch (e) {
      debugPrint('Language pack ${lang.code} failed: $e');
      _state[lang.code] = PackState.failed;
      notifyListeners();
      return false;
    }
  }

  void activate(LanguageInfo lang) {
    if (!isInstalled(lang)) return;
    _active = lang;
    notifyListeners();
  }

  /// Converts what the user said into the English the NLU understands.
  /// With no pack active, romanised Hinglish is still understood.
  String toEnglish(String transcript) {
    final pack = activePack;
    if (pack != null) return pack.toEnglish(transcript);
    return Hinglish.detect(transcript) ? Hinglish.toEnglish(transcript) : transcript;
  }
}
