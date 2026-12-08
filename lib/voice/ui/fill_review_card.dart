import 'package:flutter/material.dart';

import '../../theme/grow_colors.dart';
import '../../theme/grow_icons.dart';
import '../agent/voice_agent.dart';

/// "These are filled / please check these / still left" card.
class FillReviewCard extends StatelessWidget {
  const FillReviewCard({super.key, required this.review});
  final FillReview review;

  Widget _row(IconData icon, Color color, String label, String? value, {String? note}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 14.5, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: label, style: const TextStyle(color: GrowColors.textSecondary, fontSize: 10)),
              if (value != null) TextSpan(text: '  $value', style: const TextStyle(color: GrowColors.textPrimary, fontSize: 10.5, fontWeight: FontWeight.w500)),
              if (note != null) TextSpan(text: '\n$note', style: const TextStyle(color: GrowColors.voiceDoubtful, fontSize: 9)),
            ])),
          ),
        ]),
      );

  Widget _header(String t, int n) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Text('$t ($n)', style: const TextStyle(fontSize: 9, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: GrowColors.sectionTitle)),
      );

  @override
  Widget build(BuildContext context) {
    final r = review;
    return Container(
      key: const Key('fill_review_card'),
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: GrowColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (r.filled.isNotEmpty) _header('FILLED', r.filled.length),
        for (final e in r.filled) _row(GrowIcons.check, GrowColors.voiceFilled, e.key, e.value),
        if (r.doubtful.isNotEmpty) _header('PLEASE CHECK', r.doubtful.length),
        for (final d in r.doubtful) _row(GrowIcons.doubtful, GrowColors.voiceDoubtful, d.label, d.value, note: d.note),
        if (r.missing.isNotEmpty || r.mediaNeeded.isNotEmpty) _header('STILL LEFT', r.missing.length + r.mediaNeeded.length),
        for (final m in r.missing) _row(GrowIcons.missing, GrowColors.textHint, m, null),
        for (final m in r.mediaNeeded) _row(GrowIcons.camera, GrowColors.textHint, m, null, note: 'Do this on screen'),
        if (r.missing.isEmpty && r.doubtful.isEmpty && r.mediaNeeded.isEmpty)
          _row(GrowIcons.check, GrowColors.voiceFilled, 'All required details are filled', null),
      ]),
    );
  }
}
