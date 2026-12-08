import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';
import '../widgets/intelligence_cards.dart';

/// Home dashboard: counts + Farm Intelligence & Advisory for the most
/// recent plot. The intelligence block is the part the voice agent reads
/// out for "crop health / weather / yield / advisory" questions.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final asset = app.repo.assets.first;
    final alerts = app.repo.assets.fold<int>(0, (s, a) => s + a.alerts.length);
    final tasks = app.repo.assets.fold<int>(0, (s, a) => s + a.tasks.length);
    Widget stat(String label, int n, IconData icon, int tab) => Expanded(
          child: InkWell(
            onTap: () => app.setTab(tab),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(6)),
              child: Column(children: [
                Icon(icon, color: GrowColors.primary, size: 22.5),
                const SizedBox(height: 6),
                Text('$n', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
                Text(label, style: const TextStyle(color: GrowColors.textSecondary)),
              ]),
            ),
          ),
        );
    return Scaffold(
      appBar: const TabTitleBar(title: 'Home'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Row(children: [
          stat('Farmers', app.repo.farmers.length, GrowIcons.farmers, 1),
          const SizedBox(width: 10),
          stat('Assets', app.repo.assets.length, GrowIcons.assets, 2),
          const SizedBox(width: 10),
          stat('Tasks', tasks, GrowIcons.tasks, 3),
          const SizedBox(width: 10),
          stat('Alerts', alerts, GrowIcons.alertHistory, 2),
        ]),
        const SizedBox(height: 22),
        Row(children: [
          const Expanded(
            child: Text('Farm Intelligence & Advisory', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: GrowColors.textPrimary)),
          ),
          Text('(${asset.caName})', style: const TextStyle(color: GrowColors.textSecondary)),
        ]),
        const SizedBox(height: 12),
        IntelligenceSection(future: app.intelligence.forAsset(asset)),
      ]),
    );
  }
}
