import 'models.dart';

/// Farm Intelligence & Advisory payload for one plot.
///
/// These are exactly the parameters the voice agent needs from the
/// Cropin Intelligence APIs. `null` means "No data available" and is spoken
/// as such, mirroring the cards on the asset detail page.
class PlotIntelligence {
  const PlotIntelligence({
    required this.temperatureC,
    required this.condition,
    required this.locationLabel,
    required this.observedAt,
    this.ndvi,
    this.cropHealthStatus,
    this.cropHealthTrend,
    this.expectedYieldKgPerAcre,
    this.growthStage,
    this.weatherAdvisory,
    this.rainfallNext7DaysMm,
    this.humidityPct,
  });

  // Weather card
  final double temperatureC;
  final String condition;
  final String locationLabel;
  final DateTime observedAt;
  final double? humidityPct;
  final double? rainfallNext7DaysMm;

  // Crop Health card (satellite)
  final double? ndvi;
  final String? cropHealthStatus; // Good / Moderate / Poor
  final String? cropHealthTrend; // improving / stable / declining

  // Yield & Growth card
  final double? expectedYieldKgPerAcre;
  final String? growthStage;

  // Weather & Climate Advisory card
  final String? weatherAdvisory;
}

abstract class IntelligenceService {
  Future<PlotIntelligence> forAsset(Asset asset);
}

/// Mock implementation. Replace with the real Cropin Intelligence client.
class MockIntelligenceService implements IntelligenceService {
  @override
  Future<PlotIntelligence> forAsset(Asset asset) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final audited = asset.isAudited && asset.displayArea > 1;
    return PlotIntelligence(
      temperatureC: 29.7,
      condition: 'Partly Cloudy',
      locationLabel: asset.location,
      observedAt: DateTime(2026, 12, 8, 14),
      humidityPct: 62,
      rainfallNext7DaysMm: 4,
      ndvi: audited ? 0.61 : null,
      cropHealthStatus: audited ? 'Good' : null,
      cropHealthTrend: audited ? 'stable' : null,
      expectedYieldKgPerAcre: audited ? 5200 : null,
      growthStage: audited ? 'Head formation' : null,
      weatherAdvisory:
          'Light showers likely later this week. Hold irrigation for 2 days and avoid spraying before rain.',
    );
  }
}
