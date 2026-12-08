import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';
import 'assets_tab.dart';
import 'tasks_tab.dart';

/// Fill Task: step 1 select assets, step 2 select a common task.
class FillTaskScreen extends StatefulWidget {
  const FillTaskScreen({super.key});
  @override
  State<FillTaskScreen> createState() => _FillTaskScreenState();
}

class _FillTaskScreenState extends State<FillTaskScreen> {
  late final AppState _app = AppScope.read(context);
  final _handle = ScreenHandle('fill_task');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _app.register(_handle));
  }

  @override
  void dispose() {
    _app.unregister(_handle);
    super.dispose();
  }

  Widget _searchBox(String hint, {bool button = false}) => Container(
        height: 56,
        decoration: BoxDecoration(
          color: GrowColors.inputFill,
          border: Border.all(color: GrowColors.inputBorder),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          if (!button) const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Icon(GrowIcons.search, size: 24, color: GrowColors.primary)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: button ? 18 : 0),
              child: Text(hint, style: const TextStyle(fontSize: 13.5, color: GrowColors.textHint)),
            ),
          ),
          if (button)
            Container(
              width: 60,
              decoration: const BoxDecoration(color: GrowColors.primary, borderRadius: BorderRadius.horizontal(right: Radius.circular(6))),
              child: const Icon(GrowIcons.search, color: Colors.white, size: 24),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: const GrowAppBar(title: 'Fill Task'),
      body: app.taskStepTwo ? _stepTwo(app) : _stepOne(app),
      bottomNavigationBar: app.taskStepTwo
          ? BottomActions(left: 'Cancel', right: 'Modify Selection', onLeft: () => Navigator.pop(context), onRight: () => app.setTaskStep(false))
          : Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: SafeArea(
                top: false,
                child: Row(children: [
                  Expanded(child: GrowOutlinedButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
                  const SizedBox(width: 16),
                  Expanded(child: GrowPrimaryButton(label: 'Next', onPressed: app.taskSelection.isEmpty ? null : () => app.setTaskStep(true))),
                ]),
              ),
            ),
    );
  }

  Widget _stepOne(AppState app) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 140), children: [
        _searchBox('Search Assets', button: true),
        const SizedBox(height: 22),
        Row(children: [
          const Expanded(child: Text('Select Assets', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600))),
          TextButton.icon(
              onPressed: () {},
              icon: const Icon(GrowIcons.filter, color: GrowColors.primary),
              label: const Text('Filters', style: TextStyle(fontSize: 13.5, color: GrowColors.primary))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text('${app.taskSelection.length} CAs Selected', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
          TextButton(
              onPressed: app.selectAllTaskAssets,
              child: const Text('Select All', style: TextStyle(fontSize: 13.5, color: GrowColors.textPrimary, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 10),
        // Same order as the production list: task-plan project first.
        for (final a in [...app.repo.assets.where((a) => a.project == 'Gopal Task Demo'), ...app.repo.assets.where((a) => a.project != 'Gopal Task Demo')])
          AssetCard(
            asset: a,
            onTap: () => app.toggleTaskAsset(a.caName),
            leading: SizedBox(
              width: 30,
              height: 30,
              child: Checkbox(value: app.taskSelection.contains(a.caName), onChanged: (v) => app.toggleTaskAsset(a.caName, v)),
            ),
          ),
      ]);

  Widget _stepTwo(AppState app) {
    final tasks = app.commonTasks;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.all(16), child: _searchBox('Search plan name')),
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Text('Select Task', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: GrowColors.sectionTitle)),
      ),
      Expanded(
        child: tasks.isEmpty
            ? const EmptyState(
                illustration: NoTaskIllustration(),
                icon: GrowIcons.noTask, title: 'No Common Task', message: 'No common tasks found that can be bulk filled\nacross the selected assets/plot')
            : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                for (final t in tasks)
                  InkWell(
                    onTap: () => app.toast('Opening $t'),
                    child: TaskCard(title: t, subtitle: '${app.taskSelection.length} assets'),
                  ),
              ]),
      ),
    ]);
  }
}
