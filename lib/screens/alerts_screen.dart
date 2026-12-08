import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../voice/nlu/date_parser.dart';
import '../widgets/grow_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.asset});
  final Asset asset;
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle = ScreenHandle('alerts', asset: widget.asset);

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
    AppScope.of(context);
    final a = widget.asset;
    final raise = SizedBox(
      width: 235,
      height: 56,
      child: ElevatedButton(
        key: const Key('raise_alert_button'),
        style: ElevatedButton.styleFrom(
          backgroundColor: GrowColors.greenButton,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
          elevation: 0,
        ),
        onPressed: () => _app.openSelectAlertType(a),
        child: const Text('Raise alert', style: TextStyle(fontSize: 16.5, color: Colors.white)),
      ),
    );
    return Scaffold(
      appBar: GrowAppBar(title: 'Alerts', subtitle: '${a.name} | ${a.caName}'),
      body: a.alerts.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const EmptyState(
                    illustration: SproutIllustration(),
                    icon: GrowIcons.seedInput,
                    circleColor: GrowColors.leafCircle,
                    iconColor: GrowColors.greenButton,
                    title: 'This plot is pest & disease free',
                    message: 'There are no alerts for this plot',
                  ),
                  raise,
                ]),
              ),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 360), children: [
              for (final r in a.alerts)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(6)),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 28,
                        backgroundColor: GrowColors.avatarGrey,
                        child: Text(r.type.name[0].toUpperCase(), style: const TextStyle(fontSize: 16.5, color: GrowColors.textPrimary))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.type.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text('Affected ${r.affectedArea} acre · Loss ${r.harvestLoss}% · ${SpokenDateParser.format(r.raisedAt)}',
                            style: const TextStyle(color: GrowColors.textSecondary)),
                        if (r.comments.isNotEmpty) Text(r.comments),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 12),
              Center(child: raise),
            ]),
    );
  }
}
