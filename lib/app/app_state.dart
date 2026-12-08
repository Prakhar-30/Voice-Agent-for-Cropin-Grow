import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/grow_repository.dart';
import '../data/intelligence_service.dart';
import '../data/models.dart';
import '../forms/form_catalog.dart';
import '../forms/form_session.dart';
import '../screens/add_asset_screen.dart';
import '../screens/add_farmer_screen.dart';
import '../screens/alerts_screen.dart';
import '../screens/asset_details_screen.dart';
import '../screens/asset_filter_screen.dart';
import '../screens/fill_task_screen.dart';
import '../screens/raise_alert_screen.dart';
import '../screens/select_alert_type_screen.dart';

/// What the visible screen exposes to the voice agent.
class ScreenHandle {
  ScreenHandle(this.route, {this.form, this.asset, this.submit, this.saveDraft, this.useLocation, this.attachMedia});
  final String route;
  final FormSession? form;
  final Asset? asset;

  /// Returns an error message, or null on success.
  final Future<String?> Function()? submit;
  final Future<String?> Function()? saveDraft;
  final VoidCallback? useLocation;
  final void Function(String key)? attachMedia;
}

/// Single source of truth for the app; the UI and the voice agent both
/// drive the app through this object, so a voice action is always the
/// same code path as a tap.
class AppState extends ChangeNotifier {
  AppState({GrowRepository? repo, IntelligenceService? intelligence})
      : repo = repo ?? GrowRepository(),
        intelligence = intelligence ?? MockIntelligenceService() {
    catalog = FormCatalog(this.repo);
  }

  final GrowRepository repo;
  final IntelligenceService intelligence;
  late final FormCatalog catalog;
  final navigatorKey = GlobalKey<NavigatorState>();

  static const tabs = ['home', 'farmers', 'assets', 'tasks', 'reports'];

  // ------------------------------------------------------------ shell
  int _tab = 0;
  int get tab => _tab;
  void setTab(int i) {
    popToShell();
    _tab = i;
    notifyListeners();
  }

  void goTab(String name) => setTab(tabs.indexOf(name).clamp(0, 4));

  void popToShell() => navigatorKey.currentState?.popUntil((r) => r.isFirst);

  // ------------------------------------------------------------ screens
  final List<ScreenHandle> _screens = [];
  void register(ScreenHandle h) {
    _screens.add(h);
    notifyListeners();
  }

  void unregister(ScreenHandle h) {
    _screens.remove(h);
    // Called from State.dispose, while the widget tree is locked: tell
    // listeners once the current frame is done.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      notifyListeners();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());
    }
  }

  ScreenHandle? get topScreen => _screens.isEmpty ? null : _screens.last;
  String get route => topScreen?.route ?? tabs[_tab];
  FormSession? get activeForm => topScreen?.form;
  Asset? get currentAsset {
    for (final s in _screens.reversed) {
      if (s.asset != null) return s.asset;
    }
    return null;
  }

  // ------------------------------------------------------------ lists
  String assetQuery = '';
  String farmerQuery = '';
  AssetSort sort = AssetSort.newest;
  Set<String> varietyFilter = {};
  bool sortSheetOpen = false;

  void setAssetQuery(String q) {
    assetQuery = q;
    notifyListeners();
  }

  void setFarmerQuery(String q) {
    farmerQuery = q;
    notifyListeners();
  }

  void setSort(AssetSort s) {
    sort = s;
    sortSheetOpen = false;
    notifyListeners();
  }

  void setSortSheet(bool open) {
    sortSheetOpen = open;
    notifyListeners();
  }

  void setVarietyFilter(Set<String> f) {
    varietyFilter = f;
    notifyListeners();
  }

  List<Asset> get visibleAssets {
    var list = repo.searchAssets(assetQuery);
    if (varietyFilter.isNotEmpty) {
      list = list
          .where((a) =>
              varietyFilter.contains(a.cropVariety.toLowerCase()) ||
              varietyFilter.contains(a.crop.toLowerCase()))
          .toList();
    }
    int byName(Asset a, Asset b) => a.caName.toLowerCase().compareTo(b.caName.toLowerCase());
    switch (sort) {
      case AssetSort.nameAz:
        list.sort(byName);
      case AssetSort.nameZa:
        list.sort((a, b) => byName(b, a));
      case AssetSort.areaMinMax:
        list.sort((a, b) => a.declaredArea.compareTo(b.declaredArea));
      case AssetSort.areaMaxMin:
        list.sort((a, b) => b.declaredArea.compareTo(a.declaredArea));
      case AssetSort.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case AssetSort.oldest:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return list;
  }

  List<Farmer> get visibleFarmers => repo.searchFarmers(farmerQuery);

  // ------------------------------------------------------------ reports
  int reportsTab = 0;
  final List<String> bulletinPath = [];
  void setReportsTab(int i) {
    reportsTab = i;
    bulletinPath.clear();
    notifyListeners();
  }

  void openBulletinFolder(String name) {
    bulletinPath
      ..clear()
      ..add(name);
    notifyListeners();
  }

  void closeBulletinFolder() {
    bulletinPath.clear();
    notifyListeners();
  }

  // ------------------------------------------------------------ fill task
  final Set<String> taskSelection = {};
  bool taskStepTwo = false;
  String? selectedTaskPlan;

  void toggleTaskAsset(String caName, [bool? value]) {
    final v = value ?? !taskSelection.contains(caName);
    v ? taskSelection.add(caName) : taskSelection.remove(caName);
    notifyListeners();
  }

  void selectAllTaskAssets() {
    taskSelection.addAll(repo.assets.map((a) => a.caName));
    notifyListeners();
  }

  void setTaskStep(bool two) {
    taskStepTwo = two;
    notifyListeners();
  }

  List<String> get commonTasks =>
      repo.commonTasks(repo.assets.where((a) => taskSelection.contains(a.caName)).toList());

  // ------------------------------------------------------------ toasts
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  void toast(String msg) => messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  // ------------------------------------------------------------ navigation
  NavigatorState get _nav => navigatorKey.currentState!;

  FormSession openAddFarmer() {
    final s = FormSession(catalog.farmer,
        initial: {'farmerCode': 'FC-${DateTime.now().millisecondsSinceEpoch}', 'isd': '+91'});
    _tab = 1;
    popToShell();
    _nav.push(MaterialPageRoute(builder: (_) => AddFarmerScreen(session: s)));
    return s;
  }

  FormSession openAddAsset({String? farmer}) {
    final s = FormSession(catalog.asset, initial: {
      'assetName': 'ASSET-${DateTime.now().millisecondsSinceEpoch}',
      'declaredAreaUnit': 'acre',
      'netStandingUnit': 'acre',
      if (farmer != null) 'belongsTo': farmer,
    });
    _tab = 2;
    popToShell();
    _nav.push(MaterialPageRoute(builder: (_) => AddAssetScreen(session: s)));
    return s;
  }

  void openAsset(Asset a) {
    _tab = 2;
    popToShell();
    _nav.push(MaterialPageRoute(builder: (_) => AssetDetailsScreen(asset: a)));
  }

  void openAlerts(Asset a) {
    if (currentAsset != a) openAsset(a);
    _nav.push(MaterialPageRoute(builder: (_) => AlertsScreen(asset: a)));
  }

  void openSelectAlertType(Asset a) {
    if (currentAsset != a) openAsset(a);
    _nav.push(MaterialPageRoute(builder: (_) => SelectAlertTypeScreen(asset: a)));
  }

  FormSession openRaiseAlert(Asset a, AlertType type, {bool replace = false}) {
    if (!replace && currentAsset != a) openAsset(a);
    final s = FormSession(catalog.alert);
    final route = MaterialPageRoute(builder: (_) => RaiseAlertScreen(asset: a, type: type, session: s));
    replace ? _nav.pushReplacement(route) : _nav.push(route);
    return s;
  }

  void openAssetFilter() {
    _tab = 2;
    popToShell();
    _nav.push(MaterialPageRoute(builder: (_) => const AssetFilterScreen()));
  }

  void openFillTask() {
    taskSelection.clear();
    taskStepTwo = false;
    selectedTaskPlan = null;
    _tab = 3;
    popToShell();
    _nav.push(MaterialPageRoute(builder: (_) => const FillTaskScreen()));
  }

  void back() => _nav.maybePop();
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}
