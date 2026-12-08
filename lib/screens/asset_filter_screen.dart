import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/grow_widgets.dart';

class AssetFilterScreen extends StatefulWidget {
  const AssetFilterScreen({super.key});
  @override
  State<AssetFilterScreen> createState() => _AssetFilterScreenState();
}

class _AssetFilterScreenState extends State<AssetFilterScreen> {
  late final AppState _app = AppScope.read(context);
  final _handle = ScreenHandle('asset_filter');
  late Set<String> _sel = {..._app.varietyFilter};

  static const _categories = [
    'Crop Variety',
    'Declared Area',
    'Croppable Areas',
    'Area Audit',
    'Sowing Date',
    'Alerts',
    'Alert Types',
    'Projects',
    'Farmers',
    'Linked Farmers ...',
    'Location',
    'Tags',
    'Tasks',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _app.register(_handle));
    _app.addListener(_sync);
  }

  void _sync() {
    if (!mounted) return;
    setState(() => _sel = {..._app.varietyFilter});
  }

  @override
  void dispose() {
    _app.removeListener(_sync);
    _app.unregister(_handle);
    super.dispose();
  }

  void _toggle(String v, [List<String> children = const []]) {
    setState(() {
      final k = v.toLowerCase();
      if (_sel.contains(k)) {
        _sel.remove(k);
        _sel.removeAll(children.map((c) => c.toLowerCase()));
      } else {
        _sel.add(k);
        _sel.addAll(children.map((c) => c.toLowerCase()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tree = _app.repo.cropVarieties;
    return Scaffold(
      appBar: const GrowAppBar(title: 'Asset Filter'),
      body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          width: 120,
          color: GrowColors.filterSide,
          child: ListView(children: [
            for (var i = 0; i < _categories.length; i++)
              Container(
                height: 60,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: i == 0 ? Colors.white : GrowColors.filterSide,
                  border: const Border(bottom: BorderSide(color: Color(0xFF7B8489))),
                ),
                child: Text(_categories[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: i == 0 ? GrowColors.primary : Colors.white, fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400)),
              ),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 140), children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                height: 50,
                decoration:
                    BoxDecoration(color: const Color(0xFFF5F6F7), border: Border.all(color: GrowColors.divider), borderRadius: BorderRadius.circular(10)),
                child: const Row(children: [
                  Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(GrowIcons.search, color: GrowColors.textHint)),
                  Text('Search Crop Varieties', style: TextStyle(color: GrowColors.textHint, fontSize: 12.5)),
                ]),
              ),
            ),
            for (final crop in tree.entries) ...[
              Container(
                color: GrowColors.filterGroup,
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _sel.contains(crop.key.toLowerCase()),
                  onChanged: (_) => _toggle(crop.key, crop.value),
                  title: Text(crop.key, style: const TextStyle(fontSize: 13)),
                ),
              ),
              for (final v in crop.value)
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: CheckboxListTile(
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _sel.contains(v.toLowerCase()),
                    onChanged: (_) => _toggle(v),
                    title: Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                  ),
                ),
            ],
          ]),
        ),
      ]),
      bottomNavigationBar: BottomActions(
        left: 'Clear All',
        right: 'Apply',
        onLeft: () => setState(_sel.clear),
        onRight: () {
          _app.setVarietyFilter(_sel);
          Navigator.pop(context);
        },
      ),
    );
  }
}
