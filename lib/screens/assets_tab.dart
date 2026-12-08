import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../data/models.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';

class AssetsTab extends StatefulWidget {
  const AssetsTab({super.key});
  @override
  State<AssetsTab> createState() => _AssetsTabState();
}

class _AssetsTabState extends State<AssetsTab> {
  final _search = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (_search.text != app.assetQuery) _search.text = app.assetQuery;
    final assets = app.visibleAssets;
    return Scaffold(
      appBar: TabSearchBar(hint: 'Search Assets', controller: _search, onSearch: app.setAssetQuery),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 120), children: [
          Row(children: [
            SizedBox(
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GrowColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
                onPressed: () => app.openAddAsset(),
                child: const Text('Add Asset', style: TextStyle(fontSize: 13.5, color: Colors.white)),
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
                              onPressed: () => app.setSortSheet(true),
                              icon: const Icon(GrowIcons.sort, color: GrowColors.primary),
                              label: const Text('Sort', style: TextStyle(fontSize: 13, color: GrowColors.primary))),
                          TextButton.icon(
                              style: _compact,
                              onPressed: app.openAssetFilter,
                              icon: const Icon(GrowIcons.filter, color: GrowColors.primary),
                              label:
                                  Text(app.varietyFilter.isEmpty ? 'Filter' : 'Filter (1)', style: const TextStyle(fontSize: 13, color: GrowColors.primary))),
                        ])))),
          ]),
          const SizedBox(height: 12),
          Text('Assets (${assets.length})', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (final a in assets) AssetCard(asset: a, onTap: () => app.openAsset(a)),
        ]),
        if (app.sortSheetOpen) ...[
          Positioned.fill(child: GestureDetector(onTap: () => app.setSortSheet(false), child: Container(color: Colors.black38))),
          Positioned(top: 0, left: 0, right: 0, child: _SortSheet(app: app)),
        ],
      ]),
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
            child: Row(children: [
              const Expanded(child: Text('Sort By', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500))),
              IconButton(onPressed: () => app.setSortSheet(false), icon: const Icon(GrowIcons.close, size: 25.5)),
            ]),
          ),
          const Divider(height: 1),
          for (final s in AssetSort.values)
            RadioListTile<AssetSort>(
              value: s,
              groupValue: app.sort,
              onChanged: (v) => app.setSort(v!),
              title: Text(s.label, style: const TextStyle(fontSize: 13.5, color: GrowColors.textPrimary)),
            ),
        ]),
      );
}

class AssetCard extends StatelessWidget {
  const AssetCard({super.key, required this.asset, this.onTap, this.leading});
  final Asset asset;
  final VoidCallback? onTap;
  final Widget? leading;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: GrowColors.inputBorder), borderRadius: BorderRadius.circular(6)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            leading ?? const Icon(GrowIcons.assets, size: 32, color: GrowColors.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(asset.caName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
                const SizedBox(height: 4),
                Text('${asset.cropVariety} (${asset.crop})', style: const TextStyle(fontSize: 13, color: GrowColors.textPrimary)),
                const SizedBox(height: 4),
                Text(asset.farmer, style: const TextStyle(color: GrowColors.textSecondary, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(asset.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: GrowColors.textSecondary, fontSize: 11.5)),
                const SizedBox(height: 10),
                AreaChip(label: formatAcre(asset.displayArea), audited: asset.isAudited),
              ]),
            ),
          ]),
        ),
      );
}

final _compact = TextButton.styleFrom(
  padding: const EdgeInsets.symmetric(horizontal: 6),
  minimumSize: const Size(0, 40),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);
