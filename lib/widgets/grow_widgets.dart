import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../voice/ui/voice_scope.dart';

/// Mic entry point. Same size/stroke as the QR and bell icons next to it.
class MicAction extends StatelessWidget {
  const MicAction({super.key, this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    final active = agent.panelOpen;
    return IconButton(
      key: const Key('mic_action'),
      tooltip: 'Grow assistant',
      onPressed: () => active ? agent.close() : agent.open(),
      icon: Icon(active ? GrowIcons.micActive : GrowIcons.mic, color: active ? GrowColors.green : color, size: 28),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell();
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        IconButton(onPressed: () {}, icon: const Icon(GrowIcons.bell, color: Colors.white, size: 30)),
        Positioned(
          right: 4,
          top: 4,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Color(0xFFC62828), shape: BoxShape.circle),
            child: const Text('17', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
          ),
        ),
      ]);
}

/// Top bar of the bottom-nav tabs: ☰ [Search ___ |🔍] 🎙 ▣ 🔔
class TabSearchBar extends StatelessWidget implements PreferredSizeWidget {
  const TabSearchBar({super.key, required this.hint, required this.controller, required this.onSearch});
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onSearch;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      leading: IconButton(onPressed: () {}, icon: const Icon(GrowIcons.menu, size: 30)),
      title: Container(
        height: 40,
        decoration: BoxDecoration(color: const Color(0xFFC4C9CC), borderRadius: BorderRadius.circular(4)),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSearch,
              style: const TextStyle(fontSize: 15, color: GrowColors.textPrimary),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF5E6A70), fontSize: 15),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),
          InkWell(
            onTap: () => onSearch(controller.text),
            child: Container(
              width: 46,
              height: 40,
              decoration: const BoxDecoration(
                color: GrowColors.greenSearch,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
              ),
              child: const Icon(GrowIcons.search, color: Colors.white),
            ),
          ),
        ]),
      ),
      actions: [
        const MicAction(),
        IconButton(onPressed: () {}, icon: const Icon(GrowIcons.qr, size: 28)),
        const _Bell(),
      ],
    );
  }
}

/// Title-only top bar used on Home and Reports: ☰  Title  🎙 ▣ 🔔
class TabTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const TabTitleBar({super.key, required this.title});
  final String title;
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(onPressed: () {}, icon: const Icon(GrowIcons.menu, size: 30)),
        title: Text(title),
        actions: [
          const MicAction(),
          IconButton(onPressed: () {}, icon: const Icon(GrowIcons.qr, size: 28)),
          const _Bell(),
        ],
      );
}

/// Pushed-screen bar: ←  Title / subtitle  [actions]
class GrowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GrowAppBar({super.key, required this.title, this.subtitle, this.actions = const [], this.showMic = true});
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showMic;

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 64 : 72);

  @override
  Widget build(BuildContext context) => AppBar(
        leading: IconButton(icon: const Icon(GrowIcons.back, size: 28), onPressed: () => Navigator.of(context).maybePop()),
        title: subtitle == null
            ? Text(title)
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(subtitle!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
              ]),
        actions: [if (showMic) const MicAction(), ...actions],
      );
}

class GrowPrimaryButton extends StatelessWidget {
  const GrowPrimaryButton({super.key, required this.label, this.onPressed, this.color = GrowColors.primary, this.height = 56});
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            disabledBackgroundColor: GrowColors.disabled,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
          ),
          child: Text(label),
        ),
      );
}

class GrowOutlinedButton extends StatelessWidget {
  const GrowOutlinedButton({super.key, required this.label, this.onPressed, this.height = 56});
  final String label;
  final VoidCallback? onPressed;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: GrowColors.primary,
            side: const BorderSide(color: GrowColors.primary, width: 1.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
          ),
          child: Text(label),
        ),
      );
}

/// Cancel / primary pair pinned to the bottom of forms and pickers.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.left, required this.right, this.onLeft, this.onRight});
  final String left;
  final String right;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SafeArea(
          top: false,
          child: Row(children: [
            Expanded(child: GrowOutlinedButton(label: left, onPressed: onLeft)),
            const SizedBox(width: 16),
            Expanded(child: GrowPrimaryButton(label: right, onPressed: onRight)),
          ]),
        ),
      );
}

class AreaChip extends StatelessWidget {
  const AreaChip({super.key, required this.label, this.audited = true});
  final String label;
  final bool audited;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: audited ? GrowColors.chipGreenBg : Colors.white,
          border: Border.all(color: audited ? GrowColors.chipGreen : GrowColors.textPrimary, width: 1.4),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(label,
            style: TextStyle(
                color: audited ? GrowColors.chipGreen : GrowColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
      );
}

class SectionGap extends StatelessWidget {
  const SectionGap({super.key, this.height = 10});
  final double height;
  @override
  Widget build(BuildContext context) => Container(height: height, color: GrowColors.sectionGap);
}

class GrowBottomNav extends StatelessWidget {
  const GrowBottomNav({super.key});
  static const _items = [
    (GrowIcons.home, 'Home'),
    (GrowIcons.farmers, 'Farmers'),
    (GrowIcons.assets, 'Assets'),
    (GrowIcons.tasks, 'Tasks'),
    (GrowIcons.reports, 'Reports'),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, -1))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: InkWell(
                  key: Key('nav_${_items[i].$2.toLowerCase()}'),
                  onTap: () => app.setTab(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(_items[i].$1, size: 32, color: app.tab == i ? GrowColors.green : const Color(0xFF6B7378)),
                    const SizedBox(height: 2),
                    Text(_items[i].$2,
                        style: TextStyle(fontSize: 13, color: app.tab == i ? GrowColors.green : const Color(0xFF6B7378))),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Cropin's illustrated empty state (title + description, centered).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.circleColor = const Color(0xFFF0F0F0), this.iconColor = const Color(0xFF5D6162)});
  final IconData icon;
  final String title;
  final String message;
  final Color circleColor;
  final Color iconColor;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
              child: Icon(icon, size: 110, color: iconColor),
            ),
            const SizedBox(height: 40),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: GrowColors.sectionTitle, height: 1.4)),
          ]),
        ),
      );
}
