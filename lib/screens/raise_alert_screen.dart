import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../forms/form_session.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../voice/ui/voice_fill_banner.dart';
import '../widgets/form_fields.dart';
import '../widgets/grow_widgets.dart';
import 'select_alert_type_screen.dart';

class RaiseAlertScreen extends StatefulWidget {
  const RaiseAlertScreen({super.key, required this.asset, required this.type, required this.session});
  final Asset asset;
  final AlertType type;
  final FormSession session;
  @override
  State<RaiseAlertScreen> createState() => _RaiseAlertScreenState();
}

class _RaiseAlertScreenState extends State<RaiseAlertScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle =
      ScreenHandle('raise_alert', form: widget.session, asset: widget.asset, submit: _save, attachMedia: widget.session.markAttached);
  bool _impacted = true;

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

  Future<String?> _save() async {
    final s = widget.session;
    if (s.missingRequired.isNotEmpty) return 'Please fill ${s.missingRequired.map((f) => f.label).join(', ')}.';
    widget.asset.alerts.add(RaisedAlert(
      type: widget.type,
      affectedArea: double.tryParse(s.value('affectedArea')) ?? 0,
      harvestLoss: double.tryParse(s.value('harvestLoss')) ?? 0,
      comments: s.value('comments'),
      raisedAt: DateTime.now(),
    ));
    _app.toast('Alert raised on ${widget.asset.caName}');
    if (mounted) Navigator.pop(context);
    return null;
  }

  Widget _box(String title, String value) => Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        color: const Color(0xFFE9ECEF),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: GrowColors.sectionTitle, letterSpacing: 0.4)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: GrowColors.textPrimary)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final a = widget.asset;
    return Scaffold(
      appBar: GrowAppBar(title: 'Raise alert', subtitle: '${a.name} | ${a.caName}'),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(padding: const EdgeInsets.only(bottom: 360), children: [
          const VoiceFillBanner(subtitle: 'Say affected area, loss %, comments'),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              InkWell(
                onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SelectAlertTypeScreen(asset: a))),
                child: Container(
                  padding: const EdgeInsets.only(bottom: 12),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF6B7F89), width: 2))),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Alert Type', style: TextStyle(color: GrowColors.sectionTitle)),
                        const SizedBox(height: 4),
                        Text(widget.type.label, style: const TextStyle(fontSize: 18, color: GrowColors.sectionTitle)),
                      ]),
                    ),
                    const Icon(GrowIcons.chevronRight, color: GrowColors.textSecondary),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              _box('DESCRIPTION', widget.type.description),
              _box('SYMPTOMS', widget.type.symptoms),
              _box('ADVICE', widget.type.advice),
              Row(children: [
                Checkbox(value: _impacted, onChanged: (v) => setState(() => _impacted = v ?? false)),
                const SizedBox(width: 8),
                const Text('IMPACTED AREA', style: TextStyle(fontSize: 17, color: GrowColors.sectionTitle, fontWeight: FontWeight.w500)),
              ]),
              const SizedBox(height: 6),
              const Text('Additional Information', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
              const SizedBox(height: 18),
              SessionField(session: s, spec: s.schema.field('affectedArea')!),
              SessionField(session: s, spec: s.schema.field('harvestLoss')!),
              const SizedBox(height: 10),
              const Text('Additional Attribute', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
              const SizedBox(height: 24),
              SessionField(session: s, spec: s.schema.field('comments')!),
              const FieldLabel('Take Photos', required: true),
              Align(
                alignment: Alignment.centerLeft,
                child: MediaTile(label: 'Take Photos', attached: s.isAttached('photos'), onTap: () => s.markAttached('photos')),
              ),
            ]),
          ),
        ]),
      ),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: SafeArea(
          top: false,
          child: GrowPrimaryButton(
            label: 'Save',
            onPressed: () async {
              final err = await _save();
              if (err != null) _app.toast(err);
            },
          ),
        ),
      ),
    );
  }
}
