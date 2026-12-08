class Farmer {
  Farmer({
    required this.name,
    required this.code,
    required this.address,
    this.mobile = '',
    this.project = '',
    this.assets = 0,
    this.projects = 0,
    this.forms = 0,
  });

  final String name;
  final String code;
  final String address;
  final String mobile;
  final String project;
  int assets;
  int projects;
  int forms;
}

class Asset {
  Asset({
    required this.name,
    required this.caName,
    required this.cropVariety,
    required this.crop,
    required this.farmer,
    required this.location,
    required this.declaredArea,
    this.auditedArea,
    this.irrigationType = '',
    this.soilType = '',
    this.sowingDate,
    this.project = '',
    required this.createdAt,
    this.tasks = const [],
  });

  final String name; // e.g. "begur plot 4"
  final String caName; // e.g. "begur plot 4/CA-1"
  final String cropVariety; // e.g. "Gopal Farm Broccoli"
  final String crop; // e.g. "Broccoli"
  final String farmer;
  final String location;
  final double declaredArea; // acres
  final double? auditedArea;
  final String irrigationType;
  final String soilType;
  DateTime? sowingDate;
  final String project;
  final DateTime createdAt;
  final List<String> tasks;
  final List<RaisedAlert> alerts = [];

  /// Area chip is green once the plot has been audited (as in the app).
  bool get isAudited => auditedArea != null;
  double get displayArea => auditedArea ?? declaredArea;
}

/// A crop-calendar task with a due date (package of practices).
/// Unscheduled tasks are the ad-hoc task forms listed on a plot
/// ([Asset.tasks]) that can be filled at any time.
class ScheduledTask {
  ScheduledTask({required this.name, required this.asset, required this.due, this.done = false});
  final String name;
  final Asset asset;
  final DateTime due;
  bool done;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Due today", "Due tomorrow", "Overdue · 6 Dec", "Due 10 Dec".
String dueLabel(DateTime due, DateTime today) {
  final d = DateTime(due.year, due.month, due.day);
  final t = DateTime(today.year, today.month, today.day);
  final diff = d.difference(t).inDays;
  final date = '${d.day} ${_months[d.month - 1]}';
  if (diff == 0) return 'Due today';
  if (diff == 1) return 'Due tomorrow';
  if (diff < 0) return 'Overdue · $date';
  return 'Due $date';
}

class AlertType {
  const AlertType(this.name, this.category,
      {this.description = '--', this.symptoms = '--', this.advice = '--'});
  final String name;
  final String category;
  final String description;
  final String symptoms;
  final String advice;
  String get label => '$name ($category)';
}

class RaisedAlert {
  RaisedAlert({
    required this.type,
    required this.affectedArea,
    required this.harvestLoss,
    this.comments = '',
    required this.raisedAt,
  });
  final AlertType type;
  final double affectedArea;
  final double harvestLoss;
  final String comments;
  final DateTime raisedAt;
}

class BulletinEntry {
  const BulletinEntry(this.name, {this.isFolder = false, this.children = const []});
  final String name;
  final bool isFolder;
  final List<BulletinEntry> children;
}

enum AssetSort { nameAz, nameZa, areaMinMax, areaMaxMin, newest, oldest }

extension AssetSortLabel on AssetSort {
  String get label => switch (this) {
        AssetSort.nameAz => 'Name - a to z',
        AssetSort.nameZa => 'Name - z to a',
        AssetSort.areaMinMax => 'Declared area of asset - min to max',
        AssetSort.areaMaxMin => 'Declared area of asset - max to min',
        AssetSort.newest => 'Creation date - Newest - Oldest',
        AssetSort.oldest => 'Creation date - Oldest - Newest',
      };
}

/// Formats an area the way the app does (comma decimal separator).
String formatAcre(double v) {
  final s = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return '${s.replaceAll('.', ',')} acre';
}
