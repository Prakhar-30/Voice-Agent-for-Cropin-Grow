import 'package:flutter/material.dart';

import 'app/app_state.dart';
import 'screens/home_shell.dart';
import 'theme/grow_theme.dart';
import 'voice/agent/voice_agent.dart';
import 'voice/ui/voice_panel.dart';
import 'voice/ui/voice_scope.dart';

class CropinGrowApp extends StatelessWidget {
  const CropinGrowApp({super.key, required this.app, required this.agent});
  final AppState app;
  final VoiceAgent agent;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: app,
      child: VoiceScope(
        agent: agent,
        child: MaterialApp(
          title: 'Cropin Grow',
          debugShowCheckedModeBanner: false,
          theme: GrowTheme.light(),
          navigatorKey: app.navigatorKey,
          scaffoldMessengerKey: app.messengerKey,
          // The assistant panel lives above the Navigator so it stays open
          // while the agent moves between screens.
          builder: (context, child) => VoicePanelHost(child: child!),
          home: const HomeShell(),
        ),
      ),
    );
  }
}
