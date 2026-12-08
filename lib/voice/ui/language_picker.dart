import 'package:flutter/material.dart';

import '../../theme/grow_colors.dart';
import '../../theme/grow_icons.dart';
import '../language/language_pack_manager.dart';
import '../language/languages.dart';
import 'voice_scope.dart';

/// Language-pack picker, styled like the app's "Sort By" sheet (title + ✕,
/// radio rows). Only English is in the APK; other languages download on
/// demand the first time the user needs them.
class LanguagePicker extends StatefulWidget {
  const LanguagePicker({super.key});
  @override
  State<LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<LanguagePicker> {
  LanguageInfo? _selected;

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    final mgr = agent.languages;
    _selected ??= agent.suggestedLanguage ?? mgr.active;
    return ListenableBuilder(
      listenable: mgr,
      builder: (context, _) {
        final sel = _selected!;
        final st = mgr.state(sel);
        final downloading = st == PackState.downloading;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
            child: Row(children: [
              const Expanded(
                child: Text('Choose your language',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, color: GrowColors.textPrimary)),
              ),
              IconButton(onPressed: agent.dismissLanguagePicker, icon: const Icon(GrowIcons.close, size: 22.5, color: GrowColors.textPrimary)),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Download a voice pack once, then speak in your language even offline.',
                style: TextStyle(color: GrowColors.textSecondary, fontSize: 10.5)),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final region in LanguageRegion.values) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Text(switch (region) {
                    LanguageRegion.bundled => 'INSTALLED',
                    LanguageRegion.indian => 'INDIAN LANGUAGES',
                    LanguageRegion.international => 'INTERNATIONAL',
                  }, style: const TextStyle(fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w700, color: GrowColors.sectionTitle)),
                ),
                for (final l in Languages.all.where((x) => x.region == region)) _tile(l, mgr),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: downloading
                ? Column(children: [
                    LinearProgressIndicator(
                      value: mgr.progress(sel),
                      minHeight: 6,
                      color: GrowColors.green,
                      backgroundColor: GrowColors.divider,
                    ),
                    const SizedBox(height: 8),
                    Text('Downloading ${sel.name} pack… ${(mgr.progress(sel) * 100).round()}%',
                        style: const TextStyle(color: GrowColors.textSecondary)),
                  ])
                : SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      key: const Key('language_continue'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GrowColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => agent.pickLanguage(sel),
                      child: Text(
                        mgr.isInstalled(sel) ? 'Continue in ${sel.name}' : 'Download ${_size(sel)} & continue',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
          ),
        ]);
      },
    );
  }

  static String _size(LanguageInfo l) => l.packSizeMb < 1 ? '< 1 MB' : '${l.packSizeMb.toStringAsFixed(0)} MB';

  Widget _tile(LanguageInfo l, LanguagePackManager mgr) {
    final st = mgr.state(l);
    final trailing = switch (st) {
      PackState.installed => const Icon(GrowIcons.check, color: GrowColors.voiceFilled, size: 16),
      PackState.downloading => SizedBox(
          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, value: mgr.progress(l), color: GrowColors.green)),
      PackState.failed => const Text('Retry', style: TextStyle(color: GrowColors.voiceDoubtful)),
      PackState.notInstalled => Text(_size(l), style: const TextStyle(color: GrowColors.textHint)),
    };
    // English ships in the app; its offline speech model is optional.
    final englishOffline = l.bundled && l.hasOfflineSpeech && mgr.speechModels != null;
    final offlineProgress = mgr.offlineProgress(l);
    return RadioListTile<String>(
      key: Key('lang_${l.code}'),
      dense: true,
      value: l.code,
      groupValue: _selected?.code,
      onChanged: (_) => setState(() => _selected = l),
      title: Text(l.nativeName, style: const TextStyle(fontSize: 13, color: GrowColors.textPrimary)),
      subtitle: Text(
        [
          if (!l.bundled) l.name,
          if (mgr.hasOfflineSpeech(l)) 'works offline' else if (!l.hasOfflineSpeech) "uses the phone's speech recognition",
        ].join(' · '),
        style: const TextStyle(fontSize: 11),
      ),
      secondary: !englishOffline || mgr.hasOfflineSpeech(l)
          ? trailing
          : offlineProgress != null
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, value: offlineProgress, color: GrowColors.green))
              : TextButton(
                  key: const Key('offline_speech_en'),
                  onPressed: () => mgr.downloadOfflineSpeech(l),
                  child: Text('Offline speech · ${_size(l)}', style: const TextStyle(fontSize: 11, color: GrowColors.primary)),
                ),
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}
