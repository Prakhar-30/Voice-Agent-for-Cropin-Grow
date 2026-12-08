import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';

class SelectAlertTypeScreen extends StatefulWidget {
  const SelectAlertTypeScreen({super.key, required this.asset});
  final Asset asset;
  @override
  State<SelectAlertTypeScreen> createState() => _SelectAlertTypeScreenState();
}

class _SelectAlertTypeScreenState extends State<SelectAlertTypeScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle = ScreenHandle('select_alert_type', asset: widget.asset);
  String _q = '';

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

  @override
  Widget build(BuildContext context) {
    final types = _app.repo.alertTypes.where((t) => t.name.toLowerCase().contains(_q.toLowerCase())).toList();
    return Scaffold(
      appBar: const GrowAppBar(title: 'Select alert type'),
      body: ListView(padding: const EdgeInsets.only(bottom: 360), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(
              hintText: 'Search Alert Types',
              suffixIcon: Icon(GrowIcons.search, color: GrowColors.textSecondary),
              border: UnderlineInputBorder(),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: GrowColors.textSecondary)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: GrowColors.primary)),
            ),
          ),
        ),
        for (final t in types) ...[
          InkWell(
            key: Key('alert_type_${t.name}'),
            onTap: () => _app.openRaiseAlert(widget.asset, t, replace: true),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(children: [
                CircleAvatar(
                    radius: 40,
                    backgroundColor: GrowColors.avatarGrey,
                    child: Text(t.name[0].toUpperCase(), style: const TextStyle(fontSize: 30, color: GrowColors.sectionTitle))),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name, style: const TextStyle(fontSize: 20, color: GrowColors.sectionTitle, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    Text(t.category, style: const TextStyle(fontSize: 17, color: GrowColors.sectionTitle)),
                  ]),
                ),
                const Icon(GrowIcons.info, color: GrowColors.greenInfo, size: 34),
              ]),
            ),
          ),
          const Divider(height: 2, thickness: 2, color: GrowColors.divider),
        ],
      ]),
    );
  }
}
