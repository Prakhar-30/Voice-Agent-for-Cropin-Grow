import 'models.dart';

/// In-memory stand-in for the Cropin Grow backend / offline DB.
/// Seeded with the records visible in the provided screenshots.
class GrowRepository {
  /// [today] anchors the sample task dates (tests pass a fixed day).
  GrowRepository({DateTime? today}) : today = _day(today ?? DateTime.now()) {
    _seed();
  }

  final DateTime today;
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Crop-calendar tasks with due dates.
  final List<ScheduledTask> scheduledTasks = [];

  List<ScheduledTask> scheduledFor(Asset a) =>
      scheduledTasks.where((t) => t.asset == a && !t.done).toList()..sort((x, y) => x.due.compareTo(y.due));
  List<ScheduledTask> dueOn(DateTime day) =>
      scheduledTasks.where((t) => !t.done && _day(t.due) == _day(day)).toList();
  List<ScheduledTask> overdue(DateTime day) =>
      scheduledTasks.where((t) => !t.done && _day(t.due).isBefore(_day(day))).toList()..sort((x, y) => x.due.compareTo(y.due));
  List<ScheduledTask> upcoming(DateTime day) =>
      scheduledTasks.where((t) => !t.done && _day(t.due).isAfter(_day(day))).toList()..sort((x, y) => x.due.compareTo(y.due));

  /// Unscheduled (ad-hoc) tasks: every (task, plot) pair.
  List<({String task, Asset asset})> get unscheduledTasks => [
        for (final a in assets)
          for (final t in a.tasks) (task: t, asset: a),
      ];

  int get openTaskCount => scheduledTasks.where((t) => !t.done).length + unscheduledTasks.length;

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
    'Paddy': ['Sona Masuri', 'IR-64'],
    'Maize': ['Hybrid maize'],
    'Cotton': ['Bt cotton'],
    'Tomato': ['Arka Rakshak'],
    'Sugarcane': ['Co 86032'],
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
    'Scouting round 1': ['ASSET-1791835637896/CA-1', 'mandya paddy 1/CA-1', 'mandya paddy 2/CA-1'],
    'Irrigation check': ['mandya paddy 1/CA-1', 'mandya paddy 2/CA-1', 'kolar tomato east/CA-1'],
    'Pest scouting': ['raichur cotton 1/CA-1', 'raichur cotton 2/CA-1', 'kolar tomato east/CA-1'],
    'Harvest readiness': ['belagavi cane block/CA-1', 'davangere maize 1/CA-1'],
  };

  void _seed() {
    farmers.addAll([
      Farmer(name: 'karmona farmer', code: 'FC-1796196907253', address: 'Unnamed Road, Lakhisarai, Munger Division, Bihar, India', assets: 2),
      Farmer(name: 'duplicate farmer', code: '0202 24 CA-1', address: '1600, Amphitheatre Parkway, Mountain View, Santa Clara County, California', assets: 1, projects: 1),
      Farmer(name: 'Gopal Kumar', code: 'FC-1793109094599', address: 'cropin technology', assets: 3, projects: 1, forms: 2, mobile: '9845012345'),
      Farmer(name: 'Ishant Farmer', code: 'FC-1791835555011', address: 'BTM 1st Stage, Bangalore, KA', assets: 4, projects: 1),
      Farmer(name: 'farmer 1', code: 'FC-1791835555020', address: 'Kukatpally, Medchal Malkajgiri, Telangana', assets: 1, projects: 1),
      Farmer(name: 'Ramesh Gowda', code: 'FC-1791835555031', address: 'Begur, Bangalore Division, Karnataka', assets: 0),
      // Sample farmers (made-up demo data).
      Farmer(name: 'Lakshmi Devi', code: 'FC-1791835555042', address: 'Maddur, Mandya District, Karnataka', mobile: '9845123401', project: 'Karnataka Pilot', assets: 2, projects: 1, forms: 1),
      Farmer(name: 'Suresh Patil', code: 'FC-1791835555053', address: 'Sindhanur, Raichur District, Karnataka', mobile: '9845123402', project: 'Karnataka Pilot', assets: 2, projects: 1),
      Farmer(name: 'Anjali Reddy', code: 'FC-1791835555064', address: 'Mulbagal, Kolar District, Karnataka', mobile: '9845123403', project: 'Karnataka Pilot', assets: 1, projects: 1, forms: 3),
      Farmer(name: 'Mahesh Naik', code: 'FC-1791835555075', address: 'Gokak, Belagavi District, Karnataka', mobile: '9845123404', project: 'Karnataka Pilot', assets: 1, projects: 1),
      Farmer(name: 'Kavita Sharma', code: 'FC-1791835555086', address: 'Harihar, Davangere District, Karnataka', mobile: '9845123405', project: 'Karnataka Pilot', assets: 1, projects: 1),
      Farmer(name: 'Gurpreet Singh', code: 'FC-1791835555097', address: 'Khanna, Ludhiana District, Punjab', mobile: '9876543210', project: 'Durum Wheat Kharif 2026', assets: 1, projects: 1),
      Farmer(name: 'Rajesh Yadav', code: 'FC-1791835555108', address: 'Hapur, Ghaziabad District, Uttar Pradesh', mobile: '9876543211', assets: 0),
      Farmer(name: 'Meena Kumari', code: 'FC-1791835555119', address: 'Bihta, Patna District, Bihar', mobile: '9876543212', project: 'Durum Wheat Kharif 2026', assets: 1, projects: 1),
      Farmer(name: 'Venkatesh Rao', code: 'FC-1791835555120', address: 'Hoskote, Bengaluru Rural, Karnataka', mobile: '9845123406', project: 'Gopal Farm Broccoli', assets: 1, projects: 1),
      Farmer(name: 'Priya Nair', code: 'FC-1791835555131', address: 'Palakkad, Kerala', mobile: '9447123407', assets: 0),
      Farmer(name: 'Bhavesh Patel', code: 'FC-1791835555142', address: 'Anand, Gujarat', mobile: '9825123408', assets: 0),
      Farmer(name: 'Arjun Das', code: 'FC-1791835555153', address: 'Bardhaman, Purba Bardhaman, West Bengal', mobile: '9832123409', assets: 0),
      Farmer(name: 'Selvi Murugan', code: 'FC-1791835555164', address: 'Thanjavur, Tamil Nadu', mobile: '9443123410', assets: 0),
      Farmer(name: 'Srinivas Goud', code: 'FC-1791835555175', address: 'Nalgonda, Telangana', mobile: '9849123411', assets: 0),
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
      // Sample assets (made-up demo data).
      Asset(name: 'mandya paddy 1', caName: 'mandya paddy 1/CA-1', cropVariety: 'Sona Masuri', crop: 'Paddy', farmer: 'Lakshmi Devi', location: 'Maddur, Mandya District, Karnataka', declaredArea: 3.5, auditedArea: 3.2, irrigationType: 'Canal', soilType: 'Clay Loam', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 32)), tasks: ['Scouting round 1', 'Irrigation check']),
      Asset(name: 'mandya paddy 2', caName: 'mandya paddy 2/CA-1', cropVariety: 'IR-64', crop: 'Paddy', farmer: 'Lakshmi Devi', location: 'Maddur, Mandya District, Karnataka', declaredArea: 2, auditedArea: 1.9, irrigationType: 'Canal', soilType: 'Clay', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 33)), tasks: ['Scouting round 1', 'Irrigation check']),
      Asset(name: 'raichur cotton 1', caName: 'raichur cotton 1/CA-1', cropVariety: 'Bt cotton', crop: 'Cotton', farmer: 'Suresh Patil', location: 'Sindhanur, Raichur District, Karnataka', declaredArea: 8, auditedArea: 7.4, irrigationType: 'Drip', soilType: 'Black Soil', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 35)), tasks: ['Pest scouting']),
      Asset(name: 'raichur cotton 2', caName: 'raichur cotton 2/CA-1', cropVariety: 'Bt cotton', crop: 'Cotton', farmer: 'Suresh Patil', location: 'Sindhanur, Raichur District, Karnataka', declaredArea: 5, irrigationType: 'Rainfed', soilType: 'Black Soil', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 36)), tasks: ['Pest scouting']),
      Asset(name: 'kolar tomato east', caName: 'kolar tomato east/CA-1', cropVariety: 'Arka Rakshak', crop: 'Tomato', farmer: 'Anjali Reddy', location: 'Mulbagal, Kolar District, Karnataka', declaredArea: 1.5, auditedArea: 1.4, irrigationType: 'Drip', soilType: 'Red Soil', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 38)), tasks: ['Irrigation check', 'Pest scouting']),
      Asset(name: 'belagavi cane block', caName: 'belagavi cane block/CA-1', cropVariety: 'Co 86032', crop: 'Sugarcane', farmer: 'Mahesh Naik', location: 'Gokak, Belagavi District, Karnataka', declaredArea: 12, auditedArea: 11.6, irrigationType: 'Flood', soilType: 'Black Soil', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 40)), tasks: ['Harvest readiness']),
      Asset(name: 'davangere maize 1', caName: 'davangere maize 1/CA-1', cropVariety: 'Hybrid maize', crop: 'Maize', farmer: 'Kavita Sharma', location: 'Harihar, Davangere District, Karnataka', declaredArea: 6, auditedArea: 5.8, irrigationType: 'Sprinkler', soilType: 'Red Soil', project: 'Karnataka Pilot', createdAt: now.subtract(const Duration(days: 42)), tasks: ['Harvest readiness']),
      Asset(name: 'khanna wheat 1', caName: 'khanna wheat 1/CA-1', cropVariety: 'Durum wheat', crop: 'Wheat1', farmer: 'Gurpreet Singh', location: 'Khanna, Ludhiana District, Punjab', declaredArea: 9, auditedArea: 8.7, irrigationType: 'Bore well', soilType: 'Alluvial', project: 'Durum Wheat Kharif 2026', createdAt: now.subtract(const Duration(days: 45))),
      Asset(name: 'bihta wheat plot', caName: 'bihta wheat plot/CA-1', cropVariety: 'Durum wheat', crop: 'Wheat1', farmer: 'Meena Kumari', location: 'Bihta, Patna District, Bihar', declaredArea: 2.5, irrigationType: 'Canal', soilType: 'Alluvial', project: 'Durum Wheat Kharif 2026', createdAt: now.subtract(const Duration(days: 47))),
      Asset(name: 'hoskote broccoli', caName: 'hoskote broccoli/CA-1', cropVariety: 'Gopal Farm Broccoli', crop: 'Broccoli', farmer: 'Venkatesh Rao', location: 'Hoskote, Bengaluru Rural, Karnataka', declaredArea: 1, auditedArea: 0.9, irrigationType: 'Sprinkler', soilType: 'Red Soil', project: 'Gopal Farm Broccoli', createdAt: now.subtract(const Duration(days: 50))),
    ]);
    final byName = {for (final a in assets) a.name: a};
    // Scheduled tasks around today (made-up crop calendar).
    void sched(String plot, String task, int inDays) =>
        scheduledTasks.add(ScheduledTask(name: task, asset: byName[plot]!, due: today.add(Duration(days: inDays))));
    sched('begur plot 4', 'Irrigation', 0);
    sched('begur plot 4', 'Top dressing - Urea', 0);
    sched('begur plot 4', 'Weeding', -1);
    sched('begur plot 4', 'Pest scouting', 2);
    sched('Cropin plot-1', 'Fungicide spray', 0);
    sched('begur plot 3', 'Irrigation', 1);
    sched('mandya paddy 1', 'Water level check', 0);
    sched('mandya paddy 1', 'Second split fertilizer', 4);
    sched('raichur cotton 1', 'Bollworm scouting', 0);
    sched('raichur cotton 1', 'Pheromone trap check', -2);
    sched('kolar tomato east', 'Drip fertigation', 0);
    sched('kolar tomato east', 'Staking', 1);
    sched('belagavi cane block', 'Harvest readiness check', 5);
    sched('davangere maize 1', 'Grain moisture check', 3);
    sched('khanna wheat 1', 'First irrigation (CRI stage)', 2);

    // A few raised alerts so the alert questions have answers.
    byName['raichur cotton 1']!.alerts.add(RaisedAlert(type: alertTypes[0], affectedArea: 1.5, harvestLoss: 10, comments: 'Leaf spots on lower canopy', raisedAt: now.subtract(const Duration(days: 2))));
    byName['kolar tomato east']!.alerts.add(RaisedAlert(type: alertTypes[0], affectedArea: 0.3, harvestLoss: 5, raisedAt: now.subtract(const Duration(days: 4))));
    byName['mandya paddy 1']!.alerts.add(RaisedAlert(type: alertTypes[1], affectedArea: 0.5, harvestLoss: 0, comments: 'Bund not maintained', raisedAt: now.subtract(const Duration(days: 6))));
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
