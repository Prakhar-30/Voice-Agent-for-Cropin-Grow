import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../forms/form_session.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../voice/ui/voice_fill_banner.dart';
import '../widgets/form_fields.dart';
import '../widgets/grow_widgets.dart';

class AddAssetScreen extends StatefulWidget {
  const AddAssetScreen({super.key, required this.session});
  final FormSession session;
  @override
  State<AddAssetScreen> createState() => _AddAssetScreenState();
}

class _AddAssetScreenState extends State<AddAssetScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle =
      ScreenHandle('add_asset', form: widget.session, submit: _submit, useLocation: _useLocation, attachMedia: widget.session.markAttached);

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

  void _useLocation() {
    final s = widget.session;
    void put(String k, String v) => s.set(k, FieldState(value: v, status: FieldStatus.filled, source: FieldSource.voice));
    put('formattedAddress', '04, Begur Road, Hongasandra, Bengaluru, Karnataka 560068');
    put('country', 'India');
    put('state', 'Karnataka');
    put('city', 'Bengaluru');
    put('district', 'Bengaluru Urban');
    put('village', 'Hongasandra');
    put('pinCode', '560068');
    put('location', '12.8846, 77.6270');
  }

  Future<String?> _submit() async {
    final s = widget.session;
    if (s.missingRequired.isNotEmpty) return 'Please fill ${s.missingRequired.map((f) => f.label).join(', ')}.';
    final a = _app.repo.addAsset(s.values);
    _app.toast('Asset ${a.caName} added');
    if (mounted) Navigator.pop(context);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    Widget field(String k) => SessionField(session: s, spec: s.schema.field(k)!);
    return Scaffold(
      appBar: const GrowAppBar(title: 'Add Asset'),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(padding: const EdgeInsets.only(bottom: 360), children: [
          const VoiceFillBanner(subtitle: 'Say farmer, area, soil, irrigation…'),
          const SizedBox(height: 18),
          Center(
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF4F6F7), border: Border.all(color: GrowColors.primary)),
              child: const Icon(GrowIcons.cameraAdd, size: 36, color: GrowColors.primary),
            ),
          ),
          const SizedBox(height: 14),
          const SectionGap(),
          const SectionTitle('Primary Information'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final k in ['assetName', 'belongsTo', 'project', 'soilType', 'irrigationType']) field(k),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: field('declaredArea')),
                const SizedBox(width: 12),
                Expanded(child: field('declaredAreaUnit')),
              ]),
            ]),
          ),
          const SectionGap(),
          const SectionTitle('Address'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              InkWell(
                onTap: _useLocation,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Row(children: [
                    Icon(GrowIcons.location, color: GrowColors.green, size: 26),
                    SizedBox(width: 12),
                    Text('Use Current Location', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),
              for (final k in ['formattedAddress', 'country', 'state', 'city', 'district', 'taluka', 'village', 'landmark', 'pinCode']) field(k),
            ]),
          ),
          const SectionGap(),
          CollapsibleSection(title: 'Additional Information', children: [
            for (final k in [
              'tags',
              'ploughedDownArea',
              'ploughedDownUnit',
              'netStandingAcres',
              'netStandingUnit',
              'firstStandCount',
              'firstStandDate',
              'finalStandCount',
              'finalStandDate',
              'countDeviationReason',
              'rowRatio',
              'lastSoilTest',
              'previousYearCrop',
              'intercropping',
              'effectiveArea',
              'location',
            ])
              field(k),
            const FieldLabel('Image'),
            Align(alignment: Alignment.centerLeft, child: MediaTile(label: 'Image', attached: s.isAttached('image'), onTap: () => s.markAttached('image'))),
            const SizedBox(height: 16),
            const FieldLabel('File'),
            Align(
                alignment: Alignment.centerLeft,
                child: MediaTile(label: 'File', upload: true, attached: s.isAttached('file'), onTap: () => s.markAttached('file'))),
            const SizedBox(height: 16),
            const FieldLabel('Signature'),
            Align(
                alignment: Alignment.centerLeft,
                child: MediaTile(label: 'Signature', attached: s.isAttached('signature'), onTap: () => s.markAttached('signature'))),
            const SizedBox(height: 16),
          ]),
        ]),
      ),
      bottomNavigationBar: BottomActions(
        left: 'Cancel',
        right: 'Submit',
        onLeft: () => Navigator.pop(context),
        onRight: () async {
          final err = await _submit();
          if (err != null) _app.toast(err);
        },
      ),
    );
  }
}
