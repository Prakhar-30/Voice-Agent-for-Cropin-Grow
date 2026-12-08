import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'hinglish.dart';
import 'language_pack.dart';
import 'languages.dart';

enum PackState { notInstalled, downloading, installed, failed }

/// Fetches a pack. Production: HTTPS from the Cropin CDN.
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

/// Dev/demo downloader: simulates the network transfer and reads the pack
/// from `language_packs/` (the folder the CDN is published from).
class SimulatedPackDownloader implements PackDownloader {
  SimulatedPackDownloader({this.duration = const Duration(seconds: 3)});
  final Duration duration;

  @override
  Future<String> download(LanguageInfo lang, void Function(double) onProgress) async {
    const steps = 20;
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(duration ~/ steps);
      onProgress(i / steps);
    }
    return rootBundle.loadString('language_packs/${lang.code}.json');
  }
}

/// Keeps track of which packs are installed and which language is active.
class LanguagePackManager extends ChangeNotifier {
  LanguagePackManager({PackDownloader? downloader})
      : downloader = downloader ??
            (const String.fromEnvironment('LANG_PACK_BASE_URL').isEmpty
                ? SimulatedPackDownloader()
                : HttpPackDownloader(const String.fromEnvironment('LANG_PACK_BASE_URL')));

  final PackDownloader downloader;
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

  Future<bool> download(LanguageInfo lang) async {
    if (isInstalled(lang)) return true;
    _state[lang.code] = PackState.downloading;
    _progress[lang.code] = 0;
    notifyListeners();
    try {
      final json = await downloader.download(lang, (p) {
        _progress[lang.code] = p;
        notifyListeners();
      });
      install(LanguagePack.decode(json));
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
