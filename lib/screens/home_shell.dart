import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../widgets/grow_widgets.dart';
import 'assets_tab.dart';
import 'farmers_tab.dart';
import 'home_tab.dart';
import 'reports_tab.dart';
import 'tasks_tab.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: IndexedStack(index: app.tab, children: const [
        HomeTab(),
        FarmersTab(),
        AssetsTab(),
        TasksTab(),
        ReportsTab(),
      ]),
      bottomNavigationBar: const GrowBottomNav(),
    );
  }
}
