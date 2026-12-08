import 'package:flutter/material.dart';

import '../../theme/grow_colors.dart';
import '../../theme/grow_icons.dart';
import 'voice_scope.dart';

/// Form entry point. Mirrors the existing "Auto Detect Data · Offline first"
/// row on Add Farmer (icon, two-line title, dark pill, arrow) so voice
/// filling feels like a sibling of document auto-detect, not a bolt-on.
class VoiceFillBanner extends StatelessWidget {
  const VoiceFillBanner({super.key, this.subtitle = 'Speak all details at once'});
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    return InkWell(
      key: const Key('voice_fill_banner'),
      onTap: () => agent.panelOpen ? null : agent.open(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: GrowColors.divider)),
        ),
        child: Row(children: [
          const Icon(GrowIcons.mic, size: 32, color: GrowColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Fill by Voice', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: GrowColors.textPrimary)),
              const Text('Works in your language',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: GrowColors.primary)),
              Text(subtitle, style: const TextStyle(fontSize: 14, color: GrowColors.textSecondary)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: GrowColors.primary, borderRadius: BorderRadius.circular(20)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(GrowIcons.sparkle, color: Colors.white, size: 16),
              SizedBox(width: 4),
              Text('Voice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(width: 12),
          const Icon(GrowIcons.arrowForward, color: GrowColors.primary, size: 28),
        ]),
      ),
    );
  }
}
