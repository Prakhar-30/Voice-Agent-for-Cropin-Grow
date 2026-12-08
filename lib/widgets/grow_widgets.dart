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
      icon: Icon(active ? GrowIcons.micActive : GrowIcons.mic, color: active ? GrowColors.green : color, size: 22.5),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell();
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        IconButton(onPressed: () {}, icon: const Icon(GrowIcons.bell, color: Colors.white, size: 24)),
        Positioned(
          right: 4,
          top: 4,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Color(0xFFC62828), shape: BoxShape.circle),
            child: const Text('17', style: TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.w600)),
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
      leading: IconButton(onPressed: () {}, icon: const Icon(GrowIcons.menu, size: 24)),
      title: Container(
        height: 40,
        decoration: BoxDecoration(color: const Color(0xFFC4C9CC), borderRadius: BorderRadius.circular(4)),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSearch,
              style: const TextStyle(fontSize: 11.5, color: GrowColors.textPrimary),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF5E6A70), fontSize: 11.5),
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
        IconButton(onPressed: () {}, icon: const Icon(GrowIcons.qr, size: 22.5)),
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
        leading: IconButton(onPressed: () {}, icon: const Icon(GrowIcons.menu, size: 24)),
        title: Text(title),
        actions: [
          const MicAction(),
          IconButton(onPressed: () {}, icon: const Icon(GrowIcons.qr, size: 22.5)),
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
        leading: IconButton(icon: const Icon(GrowIcons.back, size: 22.5), onPressed: () => Navigator.of(context).maybePop()),
        title: subtitle == null
            ? Text(title)
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(subtitle!, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400)),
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
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
                color: audited ? GrowColors.chipGreen : GrowColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 11.5)),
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
                    Icon(_items[i].$1, size: 25.5, color: app.tab == i ? GrowColors.green : const Color(0xFF6B7378)),
                    const SizedBox(height: 2),
                    Text(_items[i].$2,
                        style: TextStyle(fontSize: 10, color: app.tab == i ? GrowColors.green : const Color(0xFF6B7378))),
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
  const EmptyState({super.key, this.illustration, required this.icon, required this.title, required this.message, this.circleColor = const Color(0xFFF0F0F0), this.iconColor = const Color(0xFF5D6162)});
  final Widget? illustration;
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
            illustration ??
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
                  child: Icon(icon, size: 88, color: iconColor),
                ),
            const SizedBox(height: 40),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: GrowColors.sectionTitle, height: 1.4)),
          ]),
        ),
      );
}

/// The "No Common Task" artwork: an outlined clipboard inside a struck-through
/// circle over soft grey bars.
class NoTaskIllustration extends StatelessWidget {
  const NoTaskIllustration({super.key, this.size = 150});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size * 1.25,
        height: size,
        child: CustomPaint(painter: _NoTaskPainter()),
      );
}

class _NoTaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.height * 0.38;
    final bars = Paint()..color = const Color(0xFFF1F1F1);
    for (final (dy, w) in [(-0.18, 0.95), (0.0, 1.0), (0.16, 0.85)]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, dy * s.height), width: s.width * w, height: s.height * 0.07), const Radius.circular(8)),
          bars);
    }
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    final ink = Paint()
      ..color = const Color(0xFF5D6162)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, ink);
    // clipboard
    final board = Rect.fromCenter(center: c + Offset(0, r * 0.08), width: r * 0.95, height: r * 1.15);
    canvas.drawRRect(RRect.fromRectAndRadius(board, const Radius.circular(5)), ink);
    final clip = Rect.fromCenter(center: Offset(c.dx, board.top), width: r * 0.42, height: r * 0.22);
    canvas.drawRRect(RRect.fromRectAndRadius(clip, const Radius.circular(4)), ink..style = PaintingStyle.stroke);
    for (var i = 0; i < 3; i++) {
      final y = board.top + board.height * (0.35 + i * 0.2);
      canvas.drawLine(Offset(board.left + board.width * 0.22, y), Offset(board.right - board.width * 0.22, y), ink);
    }
    // strike
    final d = r * 0.7071;
    canvas.drawLine(c + Offset(-d, -d), c + Offset(d, d), ink..strokeWidth = 3.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The alerts empty-state artwork: a smiling sprout in a pale green disc.
class SproutIllustration extends StatelessWidget {
  const SproutIllustration({super.key, this.size = 230});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: CustomPaint(painter: _SproutPainter()));
}

class _SproutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final u = s.width / 100;
    Offset p(double x, double y) => Offset(x * u, y * u);
    canvas.drawCircle(p(50, 50), 50 * u, Paint()..color = GrowColors.leafCircle);
    final outline = Paint()
      ..color = const Color(0xFF2F3B2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // ground line and soil mound
    canvas.drawLine(p(26, 86), p(74, 86), outline);
    final soil = Path()
      ..moveTo(36 * u, 86 * u)
      ..quadraticBezierTo(50 * u, 76 * u, 64 * u, 86 * u)
      ..close();
    canvas.drawPath(soil, Paint()..color = const Color(0xFFB0643A));
    canvas.drawPath(soil, outline);
    // stem
    final stem = Path()
      ..moveTo(50 * u, 82 * u)
      ..cubicTo(44 * u, 68 * u, 56 * u, 56 * u, 48 * u, 44 * u)
      ..cubicTo(46 * u, 40 * u, 48 * u, 36 * u, 49 * u, 33 * u);
    canvas.drawPath(stem, outline..strokeWidth = 1.6 * u);
    canvas.drawPath(stem, Paint()
      ..color = GrowColors.greenButton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * u);
    outline.strokeWidth = 0.9 * u;
    void leaf(Offset base, Offset tip, double bulge) {
      final mid = Offset((base.dx + tip.dx) / 2, (base.dy + tip.dy) / 2);
      final n = Offset(-(tip.dy - base.dy), tip.dx - base.dx);
      final len = n.distance;
      final k = Offset(n.dx / len, n.dy / len) * bulge * u;
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(mid.dx + k.dx, mid.dy + k.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(mid.dx - k.dx, mid.dy - k.dy, base.dx, base.dy);
      canvas.drawPath(path, Paint()..color = GrowColors.greenButton);
      canvas.drawPath(path, outline);
    }
    leaf(p(49, 70), p(34, 64), 6);
    leaf(p(50, 64), p(64, 56), 6);
    leaf(p(49, 52), p(37, 46), 5);
    leaf(p(49, 47), p(60, 40), 5);
    // head with a pink bud
    final head = Rect.fromCenter(center: p(49, 27), width: 15 * u, height: 17 * u);
    canvas.drawOval(head, Paint()..color = const Color(0xFF9CCB4A));
    canvas.drawOval(head, outline);
    final bud = Path()
      ..moveTo(46 * u, 20 * u)
      ..quadraticBezierTo(49 * u, 10 * u, 53 * u, 19 * u)
      ..close();
    canvas.drawPath(bud, Paint()..color = const Color(0xFFF08BB0));
    canvas.drawPath(bud, outline);
    // face
    final ink = Paint()..color = const Color(0xFF2F3B2A);
    canvas.drawCircle(p(46.5, 27), 0.9 * u, ink);
    canvas.drawCircle(p(51.5, 27), 0.9 * u, ink);
    canvas.drawArc(Rect.fromCenter(center: p(49, 29.5), width: 4 * u, height: 3 * u), 0.2, 2.7, false, outline);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
