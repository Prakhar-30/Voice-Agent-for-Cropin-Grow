import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../forms/form_session.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';
import '../widgets/form_fields.dart';
import '../widgets/grow_widgets.dart';

class AddFarmerScreen extends StatefulWidget {
  const AddFarmerScreen({super.key, required this.session});
  final FormSession session;
  @override
  State<AddFarmerScreen> createState() => _AddFarmerScreenState();
}

class _AddFarmerScreenState extends State<AddFarmerScreen> {
  late final AppState _app = AppScope.read(context);
  late final ScreenHandle _handle = ScreenHandle(
    'add_farmer',
    form: widget.session,
    submit: _submit,
    saveDraft: () async {
      _app.toast('Draft saved');
      if (mounted) Navigator.pop(context);
      return null;
    },
    useLocation: _useLocation,
  );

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
    put('street', 'Begur Road');
    put('village', 'Hongasandra');
    put('district', 'Bengaluru Urban');
    put('state', 'Karnataka');
    put('pinCode', '560068');
  }

  Future<String?> _submit() async {
    final s = widget.session;
    if (s.missingRequired.isNotEmpty) {
      return 'Please fill ${s.missingRequired.map((f) => f.label).join(', ')}.';
    }
    final f = _app.repo.addFarmer(s.values);
    _app.toast('Farmer ${f.name} added');
    if (mounted) Navigator.pop(context);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final schema = s.schema;
    Widget field(String k) => SessionField(session: s, spec: schema.field(k)!);
    return Scaffold(
      appBar: const GrowAppBar(title: 'Add Farmer'),
      body: ListView(padding: const EdgeInsets.only(bottom: 360), children: [
        // Existing entry point, kept exactly as is.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: GrowColors.divider))),
          child: Row(children: [
            const Icon(GrowIcons.autoDetect, size: 25.5, color: GrowColors.primary),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Auto Detect Data', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                Text('Offline first', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: GrowColors.primary)),
                Text('Fetch details from documents', style: TextStyle(fontSize: 10.5, color: GrowColors.textSecondary)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: GrowColors.primary, borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(GrowIcons.sparkle, color: Colors.white, size: 13),
                SizedBox(width: 4),
                Text('Auto', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(width: 12),
            const Icon(GrowIcons.arrowForward, color: GrowColors.primary, size: 22.5),
          ]),
        ),
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF4F6F7), border: Border.all(color: GrowColors.primary)),
            child: const Icon(GrowIcons.cameraAdd, size: 26, color: GrowColors.primary),
          ),
        ),
        const SizedBox(height: 18),
        const SectionGap(),
        const SectionTitle('Primary Information'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SessionField(session: s, spec: schema.field('farmerName')!, compactLabel: 'Farmer Name:'),
            SessionField(session: s, spec: schema.field('farmerCode')!, compactLabel: 'Farmer Code:'),
            SessionField(session: s, spec: schema.field('mobile')!, isd: schema.field('isd')),
            field('project'),
          ]),
        ),
        const SectionGap(),
        CollapsibleSection(title: 'Personal Information', children: [
          field('gender'),
          field('dob'),
          field('fatherName'),
          field('email'),
        ]),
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
                  Icon(GrowIcons.location, color: GrowColors.green, size: 22.5),
                  SizedBox(width: 12),
                  Text('Use Current Location', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),
            for (final k in ['formattedAddress', 'houseNo', 'houseName', 'street', 'village', 'district', 'state', 'pinCode']) field(k),
          ]),
        ),
      ]),
      bottomNavigationBar: BottomActions(
        left: 'Save Draft',
        right: 'Submit',
        onLeft: () => _handle.saveDraft!(),
        onRight: () async {
          final err = await _submit();
          if (err != null) _app.toast(err);
        },
      ),
    );
  }
}
