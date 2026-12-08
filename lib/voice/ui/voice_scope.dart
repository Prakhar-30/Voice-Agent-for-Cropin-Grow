import 'package:flutter/widgets.dart';

import '../agent/voice_agent.dart';

class VoiceScope extends InheritedNotifier<VoiceAgent> {
  const VoiceScope({super.key, required VoiceAgent agent, required super.child}) : super(notifier: agent);

  static VoiceAgent of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VoiceScope>()!.notifier!;
}
