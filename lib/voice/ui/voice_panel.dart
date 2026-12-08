import 'package:flutter/material.dart';

import '../../theme/grow_colors.dart';
import '../../theme/grow_icons.dart';
import '../agent/voice_agent.dart';
import 'fill_review_card.dart';
import 'language_picker.dart';
import 'voice_scope.dart';

/// Assistant panel docked above every screen (MaterialApp.builder), so it
/// survives navigation: the agent can open a page while you watch, and on
/// forms the fields fill in right above the panel.
///
/// Visual language = the app's own bottom sheets (Add Farmer / Sort By):
/// white, 20 px top radius, 22 px title with ✕, divider, brand colours.
class VoicePanelHost extends StatelessWidget {
  const VoicePanelHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    return Stack(children: [
      child,
      if (!agent.panelOpen) const _VoiceBubble(),
      if (agent.panelOpen)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Overlay(initialEntries: [
            OverlayEntry(canSizeOverlay: true, builder: (_) => const Material(color: Colors.transparent, child: _Panel())),
          ]),
        ),
    ]);
  }
}

/// Entry point: a floating mic above the bottom navigation, so no screen's
/// own layout changes. Tap = open the assistant and start listening. Drag it
/// up or down (it snaps to the nearer side) if it ever covers something.
class _VoiceBubble extends StatefulWidget {
  const _VoiceBubble();
  @override
  State<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<_VoiceBubble> {
  static const _size = 52.0;
  static double? _savedBottom; // kept across screens
  static bool _savedLeft = false;
  double? _dragTop;

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    final mq = MediaQuery.of(context);
    // Default: right side, just above the bottom navigation bar / Save button.
    final bottom = _savedBottom ?? (mq.padding.bottom + 92);
    final maxBottom = mq.size.height - mq.padding.top - 80 - _size;
    final b = bottom.clamp(mq.padding.bottom + 8, maxBottom).toDouble();
    return Positioned(
      right: _savedLeft ? null : 14,
      left: _savedLeft ? 14 : null,
      bottom: _dragTop == null ? b : null,
      top: _dragTop,
      child: GestureDetector(
        onPanUpdate: (d) => setState(() {
          _dragTop = ((_dragTop ?? (mq.size.height - b - _size)) + d.delta.dy)
              .clamp(mq.padding.top + 80, mq.size.height - mq.padding.bottom - 8 - _size)
              .toDouble();
          if (d.globalPosition.dx < mq.size.width / 2 != _savedLeft) _savedLeft = d.globalPosition.dx < mq.size.width / 2;
        }),
        onPanEnd: (_) => setState(() {
          if (_dragTop != null) _savedBottom = mq.size.height - _dragTop! - _size;
          _dragTop = null;
        }),
        child: Material(
          key: const Key('voice_bubble'),
          color: GrowColors.primary,
          shape: const CircleBorder(),
          elevation: 6,
          shadowColor: const Color(0x66000000),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => agent.open(),
            child: Semantics(
              label: 'Grow assistant: tap and speak',
              button: true,
              child: const SizedBox(width: _size, height: _size, child: Icon(GrowIcons.micActive, color: Colors.white, size: 26)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatefulWidget {
  const _Panel();
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agent = VoiceScope.of(context);
    final mq = MediaQuery.of(context);
    final maxH = mq.size.height * (agent.showLanguagePicker ? 0.78 : 0.46);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });

    return Container(
      key: const Key('voice_panel'),
      constraints: BoxConstraints(maxHeight: maxH + mq.viewInsets.bottom),
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: agent.showLanguagePicker
            ? const LanguagePicker()
            : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _header(agent),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    controller: _scroll,
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    children: [
                      for (final m in agent.messages.skip(agent.messages.length > 6 ? agent.messages.length - 6 : 0)) _bubble(m),
                      if (agent.phase == AgentPhase.listening && agent.livePartial.isNotEmpty)
                        _bubble(ChatMessage(MessageFrom.user, agent.livePartial), live: true),
                      if (agent.choices.isNotEmpty) _choices(agent),
                    ],
                  ),
                ),
                if (agent.suggestions.isNotEmpty && agent.choices.isEmpty) _chips(agent),
                if (agent.showKeyboard) _input(agent),
                _controls(agent),
              ]),
      ),
    );
  }

  Widget _header(VoiceAgent agent) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
        child: Row(children: [
          const Expanded(
            child: Text('Grow Assistant', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, color: GrowColors.textPrimary)),
          ),
          InkWell(
            key: const Key('language_chip'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => agent.handle('change language', 1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(border: Border.all(color: GrowColors.primary), borderRadius: BorderRadius.circular(16)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(agent.languages.active.nativeName,
                    style: const TextStyle(color: GrowColors.primary, fontWeight: FontWeight.w600, fontSize: 10)),
                const Icon(GrowIcons.chevronDown, size: 14.5, color: GrowColors.primary),
              ]),
            ),
          ),
          IconButton(
            key: const Key('voice_close'),
            onPressed: agent.close,
            icon: const Icon(GrowIcons.close, size: 22.5, color: GrowColors.textPrimary),
          ),
        ]),
      );

  Widget _bubble(ChatMessage m, {bool live = false}) {
    final user = m.from == MessageFrom.user;
    return Column(crossAxisAlignment: user ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
      Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: user ? (live ? GrowColors.primary.withValues(alpha: 0.65) : GrowColors.primary) : GrowColors.agentBubble,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(user ? 14 : 2),
            bottomRight: Radius.circular(user ? 2 : 14),
          ),
        ),
        child: Text(m.text,
            style: TextStyle(
              color: user ? Colors.white : GrowColors.textPrimary,
              fontSize: 11.5,
              height: 1.35,
              fontStyle: live ? FontStyle.italic : FontStyle.normal,
            )),
      ),
      if (m.review != null) FillReviewCard(review: m.review!),
    ]);
  }

  /// Numbered rows styled like the "Select alert type" list (grey circle
  /// avatar + title + subtitle).
  Widget _choices(VoiceAgent agent) => Container(
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(border: Border.all(color: GrowColors.divider), borderRadius: BorderRadius.circular(8)),
        child: Column(children: [
          for (var i = 0; i < agent.choices.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              key: Key('choice_$i'),
              leading: CircleAvatar(
                backgroundColor: GrowColors.avatarGrey,
                child: Text('${i + 1}', style: const TextStyle(color: GrowColors.textPrimary, fontWeight: FontWeight.w600)),
              ),
              title: Text(agent.choices[i].label, style: const TextStyle(color: GrowColors.textPrimary, fontSize: 12)),
              subtitle: agent.choices[i].subtitle.isEmpty ? null : Text(agent.choices[i].subtitle),
              onTap: () => agent.handle('${i + 1}', 1),
            ),
          ],
        ]),
      );

  Widget _chips(VoiceAgent agent) => SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          itemCount: agent.suggestions.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final s = agent.suggestions[i];
            final insertOnly = s.endsWith('…');
            return ActionChip(
              label: Text(s, style: const TextStyle(color: GrowColors.primary, fontSize: 10)),
              backgroundColor: Colors.white,
              side: const BorderSide(color: GrowColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              onPressed: () {
                if (insertOnly) {
                  if (!agent.showKeyboard) agent.toggleKeyboard();
                  _text.text = '${s.substring(0, s.length - 1).trim()} ';
                } else {
                  agent.submitText(s);
                }
              },
            );
          },
        ),
      );

  Widget _input(VoiceAgent agent) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
        child: Row(children: [
          Expanded(
            child: TextField(
              key: const Key('voice_text_input'),
              controller: _text,
              autofocus: true,
              textInputAction: TextInputAction.send,
              onSubmitted: (v) {
                agent.submitText(v);
                _text.clear();
              },
              decoration: const InputDecoration(hintText: 'Type instead of speaking'),
            ),
          ),
          IconButton(
            key: const Key('voice_send'),
            onPressed: () {
              agent.submitText(_text.text);
              _text.clear();
            },
            icon: const Icon(Icons.send, color: GrowColors.primary),
          ),
        ]),
      );

  Widget _controls(VoiceAgent agent) {
    final status = switch (agent.phase) {
      AgentPhase.listening => 'Listening… let go when you\'re done',
      AgentPhase.thinking => 'Working on it…',
      AgentPhase.speaking => 'Speaking… hold the mic to reply',
      AgentPhase.downloading => 'Downloading language pack…',
      AgentPhase.idle => agent.holdHint ? 'Keep holding the mic while you speak' : 'Hold the mic and speak',
    };
    final listening = agent.phase == AgentPhase.listening;
    final ring = listening ? 76 + 22 * agent.level : 76.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(
            key: const Key('voice_keyboard'),
            onPressed: agent.toggleKeyboard,
            icon: Icon(agent.showKeyboard ? GrowIcons.mic : GrowIcons.keyboard, color: GrowColors.primary, size: 22.5),
          ),
          SizedBox(
            width: 100,
            height: 100,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: ring,
                height: ring,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: listening ? GrowColors.green.withValues(alpha: 0.25) : Colors.transparent,
                ),
                child: Center(
                  child: Material(
                    color: listening ? GrowColors.green : GrowColors.primary,
                    shape: const CircleBorder(),
                    elevation: 3,
                    // Push-to-talk: records while held, sends on release.
                    child: Listener(
                      key: const Key('voice_mic'),
                      onPointerDown: (_) => agent.holdStart(),
                      onPointerUp: (_) => agent.holdEnd(),
                      onPointerCancel: (_) => agent.holdCancelled(),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: agent.phase == AgentPhase.thinking || agent.phase == AgentPhase.downloading
                            ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : const Icon(GrowIcons.micActive, color: Colors.white, size: 27),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => agent.handle('help', 1),
            icon: const Icon(Icons.help_outline, color: GrowColors.primary, size: 22.5),
          ),
        ]),
        Text(agent.micNote ?? status,
            textAlign: TextAlign.center,
            style: TextStyle(color: agent.micNote != null ? GrowColors.primary : GrowColors.textSecondary, fontSize: 10)),
      ]),
    );
  }
}
