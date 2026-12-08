import 'package:flutter/material.dart';

import '../forms/form_schema.dart';
import '../forms/form_session.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';

/// "Label*" text above each input, as in the app.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});
  final String text;
  final bool required;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: text, style: const TextStyle(fontSize: 11.5, color: GrowColors.textPrimary)),
          if (required) const TextSpan(text: '*', style: TextStyle(color: GrowColors.required)),
        ])),
      );
}

/// Renders one [FieldSpec] bound to a [FormSession]. Values arriving by
/// voice appear immediately; doubtful values get the orange outline and
/// the reason underneath so the user can fix them by touch or voice.
class SessionField extends StatefulWidget {
  const SessionField({super.key, required this.session, required this.spec, this.compactLabel, this.isd});
  final FormSession session;
  final FieldSpec spec;
  final String? compactLabel;

  /// Phone fields: the ISD picker sits inside the same box ("Isd ⌄ | Mobile Number").
  final FieldSpec? isd;

  @override
  State<SessionField> createState() => _SessionFieldState();
}

class _SessionFieldState extends State<SessionField> {
  late final TextEditingController _c = TextEditingController(text: widget.session.value(widget.spec.key));
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sync);
  }

  void _sync() {
    final v = widget.session.value(widget.spec.key);
    if (!_focus.hasFocus && _c.text != v) _c.text = v;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.session.removeListener(_sync);
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  InputDecoration _decoration(FieldState st, {Widget? suffix}) {
    final doubtful = st.status == FieldStatus.doubtful;
    final voice = st.source == FieldSource.voice && st.status == FieldStatus.filled;
    final border = doubtful ? GrowColors.voiceDoubtful : voice ? GrowColors.voiceFilled : GrowColors.inputBorder;
    OutlineInputBorder b(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      hintText: widget.isd != null ? widget.spec.label : widget.spec.hint,
      prefixIcon: widget.isd == null ? null : _isdPicker(),
      enabledBorder: b(border, doubtful || voice ? 1.6 : 1),
      focusedBorder: b(doubtful ? GrowColors.voiceDoubtful : GrowColors.primary, 1.6),
      suffixIcon: suffix ??
          (doubtful
              ? const Icon(GrowIcons.doubtful, color: GrowColors.voiceDoubtful, size: 16)
              : voice
                  ? const Icon(GrowIcons.check, color: GrowColors.voiceFilled, size: 16)
                  : null),
      helperText: doubtful ? (st.note ?? 'Please confirm') : null,
      helperStyle: const TextStyle(color: GrowColors.voiceDoubtful, fontSize: 11),
      helperMaxLines: 2,
    );
  }

  Widget _isdPicker() {
    final spec = widget.isd!;
    final st = widget.session[spec.key];
    return InkWell(
      key: Key('field_${spec.key}'),
      onTap: () async {
        final v = await showModalBottomSheet<String>(
          context: context,
          builder: (_) => SafeArea(
            child: ListView(shrinkWrap: true, children: [
              for (final o in spec.options) ListTile(title: Text(o), onTap: () => Navigator.pop(context, o)),
            ]),
          ),
        );
        if (v != null) widget.session.setManual(spec.key, v);
      },
      child: Container(
        padding: const EdgeInsets.only(left: 12, right: 8),
        margin: const EdgeInsets.only(right: 10),
        decoration: const BoxDecoration(border: Border(right: BorderSide(color: GrowColors.inputBorder))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(st.isEmpty ? 'Isd' : st.value,
              style: TextStyle(fontSize: 14, color: st.isEmpty ? GrowColors.textHint : GrowColors.textPrimary)),
          const SizedBox(width: 4),
          const Icon(GrowIcons.chevronDown, size: 18, color: GrowColors.textPrimary),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.spec;
    final st = widget.session[f.key];
    Widget input;
    switch (f.type) {
      case FieldType.select:
      case FieldType.unit:
      case FieldType.isd:
      case FieldType.multiSelect:
        final opts = f.options;
        input = InkWell(
          key: Key('field_${f.key}'),
          onTap: () async {
            final v = await showModalBottomSheet<String>(
              context: context,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                    child: Text(f.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  for (final o in opts)
                    RadioListTile<String>(
                      value: o,
                      groupValue: st.value,
                      title: Text(o),
                      onChanged: (v) => Navigator.pop(context, v),
                    ),
                ]),
              ),
            );
            if (v != null) widget.session.setManual(f.key, v);
          },
          child: InputDecorator(
            decoration: _decoration(st, suffix: const Icon(GrowIcons.chevronDown, color: GrowColors.textPrimary)),
            isEmpty: st.isEmpty,
            child: Text(st.isEmpty ? '' : st.value, style: const TextStyle(fontSize: 14, color: GrowColors.textPrimary)),
          ),
        );
      case FieldType.date:
        input = TextField(
          key: Key('field_${f.key}'),
          controller: _c,
          focusNode: _focus,
          readOnly: true,
          onTap: () async {
            final d = await showDatePicker(
                context: context, firstDate: DateTime(1930), lastDate: DateTime(2100), initialDate: DateTime.now());
            if (d != null) {
              widget.session.setManual(f.key,
                  '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}');
            }
          },
          decoration: _decoration(st, suffix: const Icon(GrowIcons.calendar, color: GrowColors.textPrimary)),
        );
      default:
        input = TextField(
          key: Key('field_${f.key}'),
          controller: _c,
          focusNode: _focus,
          readOnly: f.readOnly,
          keyboardType: f.type == FieldType.phone || f.type == FieldType.number || f.type == FieldType.area
              ? TextInputType.number
              : TextInputType.text,
          onChanged: (v) => widget.session.setManual(f.key, v),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(st),
        );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldLabel(widget.compactLabel ?? f.label, required: f.required),
        input,
      ]),
    );
  }
}

/// Grey box with camera icon: "TAKE PHOTOS".
class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.label, required this.attached, required this.onTap, this.upload = false});
  final String label;
  final bool attached;
  final VoidCallback onTap;
  final bool upload;
  @override
  Widget build(BuildContext context) {
    if (upload) {
      return InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(color: const Color(0xFFEFF2F4), borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(attached ? GrowIcons.check : GrowIcons.upload, color: attached ? GrowColors.voiceFilled : GrowColors.textPrimary),
            const SizedBox(width: 10),
            Text(attached ? '1 file attached' : 'Upload File', style: const TextStyle(fontWeight: FontWeight.w500)),
          ]),
        ),
      );
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 130,
        height: 116,
        decoration: BoxDecoration(
          color: const Color(0xFFF4F6F7),
          border: Border.all(color: GrowColors.inputBorder),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(attached ? GrowIcons.check : GrowIcons.camera, color: attached ? GrowColors.voiceFilled : GrowColors.primary, size: 24),
          const SizedBox(height: 10),
          Text(attached ? 'ADDED' : 'TAKE PHOTOS',
              style: const TextStyle(letterSpacing: 1.6, fontSize: 9, fontWeight: FontWeight.w500, color: GrowColors.textPrimary)),
        ]),
      ),
    );
  }
}

/// Collapsible section header ("Personal Information  ⌄").
class CollapsibleSection extends StatefulWidget {
  const CollapsibleSection({super.key, required this.title, required this.children, this.initiallyOpen = false});
  final String title;
  final List<Widget> children;
  final bool initiallyOpen;
  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection> {
  late bool _open = widget.initiallyOpen;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
              Icon(_open ? GrowIcons.chevronUp : GrowIcons.chevronDown, color: GrowColors.textSecondary),
            ]),
          ),
        ),
        if (_open) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children)),
      ]);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
        child: Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
      );
}
