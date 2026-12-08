import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';
import '../widgets/intelligence_cards.dart';

class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});
  static const _tabs = ['Regional Bulletins', 'Weather & Climate', 'Reports'];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: const TabTitleBar(title: 'Reports'),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 64,
          child: Row(children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                flex: i == 0 ? 11 : (i == 1 ? 10 : 6),
                child: InkWell(
                  onTap: () => app.setReportsTab(i),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: app.reportsTab == i ? GrowColors.green : Colors.transparent, width: 3)),
                    ),
                    child: Text(_tabs[i],
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: app.reportsTab == i ? GrowColors.green : GrowColors.primary)),
                  ),
                ),
              ),
          ]),
        ),
        Expanded(
          child: switch (app.reportsTab) {
            0 => _Bulletins(app: app),
            1 => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
                IntelligenceSection(future: app.intelligence.forAsset(app.repo.assets.first)),
              ]),
            _ => const EmptyState(icon: GrowIcons.reports, title: 'No reports yet', message: 'Reports shared with you will appear here'),
          },
        ),
      ]),
    );
  }
}

class _Bulletins extends StatelessWidget {
  const _Bulletins({required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) {
    final folder = app.bulletinPath.isEmpty ? null : app.repo.regionalBulletins.firstWhere((b) => b.name == app.bulletinPath.first);
    final items = folder?.children ?? app.repo.regionalBulletins;
    return ListView(padding: const EdgeInsets.only(bottom: 120), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
        child: Row(children: [
          if (folder != null)
            InkWell(
                onTap: app.closeBulletinFolder,
                child: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(GrowIcons.back, color: GrowColors.primary))),
          Expanded(
            child:
                Text(folder?.name ?? 'Regional Bulletins', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: GrowColors.sectionTitle)),
          ),
        ]),
      ),
      if (items.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('This folder is empty')),
      for (final e in items) _row(context, e),
    ]);
  }

  Widget _row(BuildContext context, BulletinEntry e) => InkWell(
        onTap: () => e.isFolder ? app.openBulletinFolder(e.name) : app.toast('Opening ${e.name}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(children: [
            Icon(e.isFolder ? GrowIcons.folder : GrowIcons.file, size: 27, color: const Color(0xFF6B7378)),
            const SizedBox(width: 22),
            Expanded(child: Text(e.name, style: const TextStyle(fontSize: 14.5, color: GrowColors.textPrimary))),
            if (e.isFolder) const Icon(GrowIcons.chevronRight, color: GrowColors.primary, size: 24),
          ]),
        ),
      );
}
