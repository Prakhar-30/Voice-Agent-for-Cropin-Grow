import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';

class FarmersTab extends StatefulWidget {
  const FarmersTab({super.key});
  @override
  State<FarmersTab> createState() => _FarmersTabState();
}

class _FarmersTabState extends State<FarmersTab> {
  final _search = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (_search.text != app.farmerQuery) _search.text = app.farmerQuery;
    final farmers = app.visibleFarmers;
    return Scaffold(
      appBar: TabSearchBar(hint: 'Search Farmers', controller: _search, onSearch: app.setFarmerQuery),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Row(children: [
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('add_farmer_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: GrowColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: () => _showAddSheet(context, app),
              child: const Text('Add Farmer', style: TextStyle(fontSize: 18, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        TextButton.icon(
                            style: _compact,
                            onPressed: () {},
                            icon: const Icon(GrowIcons.sort, color: GrowColors.primary),
                            label: const Text('Sort', style: TextStyle(fontSize: 17, color: GrowColors.primary))),
                        TextButton.icon(
                            style: _compact,
                            onPressed: () {},
                            icon: const Icon(GrowIcons.filter, color: GrowColors.primary),
                            label: const Text('Filter', style: TextStyle(fontSize: 17, color: GrowColors.primary))),
                      ])))),
        ]),
        const SizedBox(height: 14),
        Text('Farmers (${farmers.length})', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final f in farmers.take(40)) _FarmerCard(f),
      ]),
    );
  }

  void _showAddSheet(BuildContext context, AppState app) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 12, 8),
            child: Row(children: [
              const Expanded(child: Text('Add Farmer', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(GrowIcons.close, size: 30)),
            ]),
          ),
          const Divider(height: 1),
          _option(ctx, GrowIcons.addPerson, 'Add New Farmer', GrowIcons.autoDetect, 'Enter/Auto Detect data', 'Fetch details from documents', () {
            Navigator.pop(ctx);
            app.openAddFarmer();
          }),
          _option(ctx, GrowIcons.selectPerson, 'Select Existing Farmer', GrowIcons.selectCursor, 'Select from existing projects',
              'Add multiple farmers at one time', () => Navigator.pop(ctx)),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }

  Widget _option(BuildContext ctx, IconData icon, String title, IconData subIcon, String subTitle, String sub, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Row(children: [
                Icon(icon, size: 30, color: GrowColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: GrowColors.primary))),
                const Icon(GrowIcons.chevronRight, color: GrowColors.primary),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                color: const Color(0xFFF3F5F5),
                child: Row(children: [
                  Icon(subIcon, color: GrowColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(subTitle, style: const TextStyle(fontWeight: FontWeight.w600, color: GrowColors.primary)),
                      Text(sub, style: const TextStyle(color: GrowColors.textSecondary)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class _FarmerCard extends StatelessWidget {
  const _FarmerCard(this.f);
  final Farmer f;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(6)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF0F2F3), border: Border.all(color: GrowColors.inputBorder)),
            child: const Icon(GrowIcons.farmers, color: GrowColors.textSecondary, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${f.name} (${f.code})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
              const SizedBox(height: 4),
              Text(f.address, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: GrowColors.textSecondary, fontSize: 15)),
              const SizedBox(height: 2),
              Text('Assets (${f.assets}) | Projects (${f.projects}) | Forms (${f.forms})',
                  style: const TextStyle(color: GrowColors.textSecondary, fontSize: 15)),
            ]),
          ),
        ]),
      );
}

final _compact = TextButton.styleFrom(
  padding: const EdgeInsets.symmetric(horizontal: 6),
  minimumSize: const Size(0, 40),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);
