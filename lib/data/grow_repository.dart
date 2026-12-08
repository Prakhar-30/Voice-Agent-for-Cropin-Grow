import 'models.dart';

/// In-memory stand-in for the Cropin Grow backend / offline DB.
/// Seeded with the records visible in the provided screenshots.
class GrowRepository {
  GrowRepository() {
    _seed();
  }

  final List<Farmer> farmers = [];
  final List<Asset> assets = [];

  final List<String> projects = const [
    'Gopal Farm Broccoli',
    'Gopal Task Demo',
    'Durum Wheat Kharif 2026',
    'Karnataka Pilot',
  ];
  final List<String> soilTypes = const [
    'Sandy Loam', 'Clay', 'Clay Loam', 'Loam', 'Black Soil', 'Red Soil',
    'Alluvial', 'Sandy',
  ];
  final List<String> irrigationTypes = const [
    'Bore well', 'Canal', 'Drip', 'Sprinkler', 'Rainfed', 'Open well',
    'Flood',
  ];
  final List<String> areaUnits = const ['acre', 'hectare', 'gunta', 'sq m'];
  final List<String> genders = const ['Male', 'Female', 'Other'];
  final List<String> countries = const ['India', 'Mexico', 'Brazil', 'Kenya'];
  final List<String> isdCodes = const ['+91', '+52', '+55', '+254'];
  final List<String> cropOptions = const [
    'Broccoli', 'Wheat', 'Paddy', 'Maize', 'Cotton', 'Tomato', 'Sugarcane',
  ];
  final List<String> rowRatios = const ['1:1', '2:1', '3:1', '4:1', '6:2'];
  final List<String> intercroppingPercents = const ['0', '10', '25', '50', '75'];
  final List<String> tags = const ['Organic', 'Pilot', 'High Risk', 'Export'];

  /// Crop -> varieties tree (Asset Filter screen).
  final Map<String, List<String>> cropVarieties = const {
    'Broccoli': ['Gopal farm broccoli', 'Gopal task demo', 'Gopal number of plant field alert'],
    'Wheat1': ['Durum wheat'],
    'Missing Variety': [],
  };

  final List<AlertType> alertTypes = const [
    AlertType('NO FA', 'Disease',
        description: 'Fungal attack on leaves', symptoms: 'Yellow spots on leaves', advice: 'Spray recommended fungicide'),
    AlertType('brocli_alert', 'Compliance'),
    AlertType('Test Alert new', 'Compliance', advice: 'test'),
  ];

  final List<BulletinEntry> regionalBulletins = const [
    BulletinEntry('Monitoreo de presas', isFolder: true, children: [
      BulletinEntry('Monitoreo_presas_07_09_2026.xlsx'),
    ]),
    BulletinEntry('Boletín meteorológico', isFolder: true, children: [
      BulletinEntry('Boletin_meteorologico_01_12_2026.pdf'),
    ]),
    BulletinEntry('Boletín climático', isFolder: true, children: [
      BulletinEntry('Boletin_climatico_noviembre_2026.pdf'),
    ]),
    BulletinEntry('Alertas', isFolder: true, children: [
      BulletinEntry('Alerta_helada_02_12_2026.pdf'),
    ]),
    BulletinEntry('Boletín+meteorológico', isFolder: true),
    BulletinEntry('Reportes', isFolder: true),
    BulletinEntry('Alerta_tempestade_25-09-2026.pdf'),
    BulletinEntry('Monitoreo_presas_14_09_2026.xlsx'),
    BulletinEntry('BOLETÍN PRESAS_14_09_2026.pdf'),
  ];

  /// Plan name -> asset CA names that have that task (Fill Task flow).
  final Map<String, List<String>> taskPlans = {
    'mobile test epa': ['begur plot 4/CA-1', 'begur plot 3/CA-1', 'Cropin plot-1/CA-1'],
    'Fertilizer application': ['begur plot 3/CA-1', 'Cropin plot-1/CA-1'],
    'Scouting round 1': ['ASSET-1791835637896/CA-1'],
  };

  void _seed() {
    farmers.addAll([
      Farmer(name: 'karmona farmer', code: 'FC-1796196907253', address: 'Unnamed Road, Lakhisarai, Munger Division, Bihar, India', assets: 2),
      Farmer(name: 'duplicate farmer', code: '0202 24 CA-1', address: '1600, Amphitheatre Parkway, Mountain View, Santa Clara County, California', assets: 1, projects: 1),
      Farmer(name: 'Gopal Kumar', code: 'FC-1793109094599', address: 'cropin technology', assets: 3, projects: 1, forms: 2, mobile: '9845012345'),
      Farmer(name: 'Ishant Farmer', code: 'FC-1791835555011', address: 'BTM 1st Stage, Bangalore, KA', assets: 4, projects: 1),
      Farmer(name: 'farmer 1', code: 'FC-1791835555020', address: 'Kukatpally, Medchal Malkajgiri, Telangana', assets: 1, projects: 1),
      Farmer(name: 'Ramesh Gowda', code: 'FC-1791835555031', address: 'Begur, Bangalore Division, Karnataka', assets: 0),
    ]);
    // Pad to the 52 farmers the list header shows.
    for (var i = farmers.length; i < 52; i++) {
      farmers.add(Farmer(name: 'Farmer ${i + 1}', code: 'FC-17918355${(55100 + i)}', address: 'Bengaluru Urban, Karnataka'));
    }

    final now = DateTime(2026, 12, 8);
    assets.addAll([
      Asset(name: 'begur plot 4', caName: 'begur plot 4/CA-1', cropVariety: 'Gopal Number Of Plant Field Alert', crop: 'Broccoli', farmer: 'Ishant Farmer', location: '04, Begur Road, Hongasandra, Bengaluru, Karnataka', declaredArea: 10, auditedArea: 0.08, irrigationType: 'Bore well', soilType: 'Sandy Loam', project: 'Gopal Farm Broccoli', createdAt: now.subtract(const Duration(days: 1)), tasks: ['mobile test epa']),
      Asset(name: 'Cropin plot-1', caName: 'Cropin plot-1/CA-1', cropVariety: 'Gopal Farm Broccoli', crop: 'Broccoli', farmer: 'Ishant Farmer', location: 'BTM 1st Stage. 1st Stage, Bangalore, KA', declaredArea: 2, auditedArea: 0.15, irrigationType: 'Drip', soilType: 'Red Soil', project: 'Gopal Farm Broccoli', createdAt: now.subtract(const Duration(days: 3))),
      Asset(name: 'begur plot 3', caName: 'begur plot 3/CA-1', cropVariety: 'Gopal Farm Broccoli', crop: 'Broccoli', farmer: 'Ishant Farmer', location: 'Begur. Vishwapriya Nagar, Bangalore Division, Karnataka', declaredArea: 4, auditedArea: 0.08, irrigationType: 'Bore well', soilType: 'Loam', project: 'Gopal Farm Broccoli', createdAt: now.subtract(const Duration(days: 5))),
      Asset(name: '10to20', caName: '10to20/CA-1', cropVariety: 'Gopal Task Demo', crop: 'Broccoli', farmer: 'false', location: 'Yelenahalli. Bengaluru Urban, Karnataka', declaredArea: 15, auditedArea: 0.11, project: 'Gopal Task Demo', createdAt: now.subtract(const Duration(days: 9))),
      Asset(name: 'asset 1', caName: 'asset 1/CA-1', cropVariety: 'Gopal Task Demo', crop: 'Broccoli', farmer: 'farmer 1', location: 'Kukatpally. Medchal Malkajgiri, Telangana', declaredArea: 60, auditedArea: 52.31, project: 'Gopal Task Demo', createdAt: now.subtract(const Duration(days: 12))),
      Asset(name: 'ASSET-1791835637896', caName: 'ASSET-1791835637896/CA-1', cropVariety: 'Gopal Task Demo', crop: 'Broccoli', farmer: 'FARMER-1791835555045', location: 'Yelenahalli. Bengaluru Urban, Karnataka', declaredArea: 10, project: 'Gopal Task Demo', createdAt: now.subtract(const Duration(days: 20)), tasks: ['Scouting round 1']),
      Asset(name: 'durum field A', caName: 'durum field A/CA-1', cropVariety: 'Durum wheat', crop: 'Wheat1', farmer: 'karmona farmer', location: 'Lakhisarai, Munger Division, Bihar', declaredArea: 6.5, irrigationType: 'Canal', soilType: 'Alluvial', project: 'Durum Wheat Kharif 2026', createdAt: now.subtract(const Duration(days: 30))),
    ]);
  }

  // ---------------------------------------------------------------- queries
  List<Asset> searchAssets(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return List.of(assets);
    return assets
        .where((a) =>
            a.caName.toLowerCase().contains(s) ||
            a.cropVariety.toLowerCase().contains(s) ||
            a.farmer.toLowerCase().contains(s) ||
            a.location.toLowerCase().contains(s))
        .toList();
  }

  List<Farmer> searchFarmers(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return List.of(farmers);
    return farmers
        .where((f) =>
            f.name.toLowerCase().contains(s) ||
            f.code.toLowerCase().contains(s) ||
            f.address.toLowerCase().contains(s))
        .toList();
  }

  List<String> commonTasks(List<Asset> selected) {
    if (selected.isEmpty) return [];
    return taskPlans.entries
        .where((e) => selected.every((a) => e.value.contains(a.caName)))
        .map((e) => e.key)
        .toList();
  }

  Farmer addFarmer(Map<String, String> v) {
    final f = Farmer(
      name: v['farmerName'] ?? '',
      code: v['farmerCode'] ?? 'FC-${DateTime.now().millisecondsSinceEpoch}',
      address: v['formattedAddress'] ?? '',
      mobile: v['mobile'] ?? '',
      project: v['project'] ?? '',
      projects: (v['project'] ?? '').isEmpty ? 0 : 1,
    );
    farmers.insert(0, f);
    return f;
  }

  Asset addAsset(Map<String, String> v) {
    final name = v['assetName'] ?? 'ASSET-${DateTime.now().millisecondsSinceEpoch}';
    final a = Asset(
      name: name,
      caName: '$name/CA-1',
      cropVariety: v['project'] ?? '',
      crop: v['previousYearCrop'] ?? 'Broccoli',
      farmer: v['belongsTo'] ?? '',
      location: v['formattedAddress'] ?? '',
      declaredArea: double.tryParse(v['declaredArea'] ?? '') ?? 0,
      irrigationType: v['irrigationType'] ?? '',
      soilType: v['soilType'] ?? '',
      project: v['project'] ?? '',
      createdAt: DateTime.now(),
    );
    assets.insert(0, a);
    for (final f in farmers) {
      if (f.name == a.farmer) f.assets++;
    }
    return a;
  }
}
