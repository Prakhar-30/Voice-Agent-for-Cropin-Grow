import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/intelligence_service.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../voice/nlu/date_parser.dart';
import '../widgets/grow_widgets.dart';
import '../widgets/intelligence_cards.dart';
import 'tasks_tab.dart';

class AssetDetailsScreen extends StatefulWidget {
  const AssetDetailsScreen({super.key, required this.asset});
  final Asset asset;
  @override
  State<AssetDetailsScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends State<AssetDetailsScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle = ScreenHandle('asset_details', asset: widget.asset);
  late final Future<PlotIntelligence> _intel = _app.intelligence.forAsset(widget.asset);
  final _page = PageController();
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _app.register(_handle));
  }

  @override
  void dispose() {
    _app.unregister(_handle);
    _page.dispose();
    super.dispose();
  }

  Widget _action(IconData icon, String label, {bool edit = false, VoidCallback? onTap}) => InkWell(
        onTap: onTap ?? () => _app.toast(label),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 25, color: GrowColors.primary),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: GrowColors.textPrimary)),
          if (edit) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(color: GrowColors.primary, borderRadius: BorderRadius.circular(16)),
              child: const Text('Edit', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w500)),
            ),
          ],
        ]),
      );

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: GrowColors.textSecondary, fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: GrowColors.textPrimary, fontSize: 13)),
        ]),
      );

  Widget _history(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Column(children: [
            Icon(icon, size: 29, color: GrowColors.primary),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 11.5, color: GrowColors.textPrimary)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final a = widget.asset;
    final pages = [
      [
        _action(GrowIcons.areaAudit, 'Area audit', edit: true),
        _action(GrowIcons.geoTag, 'Geo Tag', edit: true),
        _action(GrowIcons.plotDetails, 'Plot Details', edit: true),
        _action(GrowIcons.reEstimate, 'Re-Estimate'),
        _action(GrowIcons.raiseAlert, 'Raise alert', onTap: () => _app.openSelectAlertType(a)),
        _action(GrowIcons.takePhotos, 'Take Photos'),
        _action(GrowIcons.gallery, 'Image Gallery'),
        _action(GrowIcons.seedInput, 'Seed Input'),
      ],
      [
        _action(GrowIcons.cropStage, 'Crop Stage'),
        _action(GrowIcons.direction, 'Direction'),
        _action(GrowIcons.rootTrace, 'Root Trace'),
        _action(GrowIcons.refreshTasks, 'Refresh Tasks'),
      ],
    ];
    return Scaffold(
      appBar: GrowAppBar(
        title: a.caName,
        subtitle: a.name,
        actions: [IconButton(onPressed: () {}, icon: const Icon(GrowIcons.phone, size: 24))],
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 360), children: [
        SizedBox(
          height: 178,
          child: PageView(
            controller: _page,
            onPageChanged: (i) => setState(() => _pageIndex = i),
            children: [
              for (final p in pages)
                GridView.count(
                  crossAxisCount: 4,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  childAspectRatio: 1.22,
                  children: p,
                ),
            ],
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < pages.length; i++)
            Container(
              margin: const EdgeInsets.all(4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: i == _pageIndex ? Colors.black : GrowColors.inputBorder),
            ),
        ]),
        const SizedBox(height: 12),
        const SectionGap(height: 6),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDate: DateTime.now());
            if (d != null) setState(() => a.sowingDate = d);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(children: [
              const Icon(GrowIcons.sowing, color: GrowColors.accentOrange, size: 25.5),
              const SizedBox(width: 14),
              Expanded(
                child: Text(a.sowingDate == null ? 'Enter Date Of Sowing' : 'Sown on ${SpokenDateParser.format(a.sowingDate!)}',
                    style: const TextStyle(color: GrowColors.accentOrange, fontSize: 13.5, fontWeight: FontWeight.w500)),
              ),
              if (a.sowingDate == null)
                const Flexible(
                    child: Text('Takes Less Than 1 Minutes', textAlign: TextAlign.end, style: TextStyle(color: GrowColors.textSecondary, fontSize: 10))),
            ]),
          ),
        ),
        const SectionGap(height: 6),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Row(children: [
              Expanded(child: Text('Farm Intelligence & Advisory', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600))),
              Text('(6)', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
              Icon(GrowIcons.chevronUp, size: 24),
            ]),
            const SizedBox(height: 16),
            IntelligenceSection(future: _intel),
          ]),
        ),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Text('PRIMARY INFORMATION', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: GrowColors.sectionTitle)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _info('Owned By', a.farmer),
                _info('Irrigation Type', a.irrigationType.isEmpty ? '--' : a.irrigationType),
                _info('Declared Area', '${formatAcre(a.declaredArea).replaceAll(' acre', '')} Acres'),
                _info('Crop', a.crop),
                _info('Survey Number', ''),
                _info('Farmer Code:', ''),
              ]),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _info('Sowing Date', a.sowingDate == null ? '--' : SpokenDateParser.format(a.sowingDate!)),
                _info('Soil Type', a.soilType.isEmpty ? '--' : a.soilType),
                _info('Audited Area', a.auditedArea == null ? '--' : '${formatAcre(a.auditedArea!).replaceAll(' acre', '')} Acres'),
                _info('Crop Variety', a.cropVariety),
              ]),
            ),
          ]),
        ),
        const Divider(),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Center(child: Text('View More', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500))),
        ),
        const SectionGap(height: 6),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Text('Tasks', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            for (final t in _app.repo.scheduledFor(a))
              TaskCard(
                  title: t.name,
                  due: dueLabel(t.due, _app.repo.today),
                  overdue: t.due.isBefore(_app.repo.today)),
            for (final t in a.tasks) TaskCard(title: t, subtitle: 'Unscheduled'),
            if (a.tasks.isEmpty && _app.repo.scheduledFor(a).isEmpty)
              const Text('No tasks', style: TextStyle(color: GrowColors.textSecondary)),
          ]),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Center(child: Text('View all tasks', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500))),
        ),
        const SectionGap(height: 6),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Text('HISTORY', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: GrowColors.sectionTitle)),
        ),
        Row(children: [
          _history(GrowIcons.alertHistory, 'Alerts', () => _app.openAlerts(a)),
          _history(GrowIcons.seedInput, 'Seed Input', () {}),
          _history(GrowIcons.weatherAlert, 'Weather Alert', () {}),
          _history(GrowIcons.rootTrace, 'Re-estimate', () {}),
        ]),
        const SizedBox(height: 16),
        const SectionGap(height: 6),
        ListTile(
          leading: const Icon(GrowIcons.closeAsset, size: 29, color: GrowColors.textSecondary),
          title: const Text('Close Asset', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          trailing: const Icon(GrowIcons.chevronRight, size: 24),
          onTap: () {},
        ),
      ]),
    );
  }
}
