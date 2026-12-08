import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});
  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  final _search = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final rows = [
      for (final a in app.repo.assets)
        for (final t in a.tasks) (task: t, asset: a.caName),
    ];
    return Scaffold(
      appBar: TabSearchBar(hint: 'Search Tasks', controller: _search, onSearch: (_) {}),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Row(children: [
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('fill_task_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: GrowColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              onPressed: app.openFillTask,
              child: const Text('Fill Task', style: TextStyle(fontSize: 13.5, color: Colors.white)),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Text('Tasks (${rows.length})', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final r in rows) TaskCard(title: r.task, subtitle: r.asset),
      ]),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(6)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(GrowIcons.tasks, size: 32, color: GrowColors.textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
              if (subtitle != null) Text(subtitle!, style: const TextStyle(color: GrowColors.textSecondary)),
              const SizedBox(height: 8),
              Row(children: [
                const CircleAvatar(
                    radius: 16, backgroundColor: GrowColors.greenButton, child: Text('C', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                const SizedBox(width: 10),
                CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFFEFEFEF),
                    child: Icon(GrowIcons.seedInput, size: 14.5, color: GrowColors.textPrimary.withValues(alpha: 0.8))),
              ]),
            ]),
          ),
        ]),
      );
}
