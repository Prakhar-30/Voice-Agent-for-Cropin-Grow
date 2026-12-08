import 'package:flutter/material.dart';

import '../data/intelligence_service.dart';
import '../theme/grow_colors.dart';
import '../theme/grow_icons.dart';

/// Weather card (blue gradient) from "Farm Intelligence & Advisory".
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.data});
  final PlotIntelligence data;

  @override
  Widget build(BuildContext context) {
    // Day and month names as the production card shows them (device locale).
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    String th(int n) => (n % 100 >= 11 && n % 100 <= 13) ? 'th' : const {1: 'st', 2: 'nd', 3: 'rd'}[n % 10] ?? 'th';
    final d = data.observedAt;
    final temp = data.temperatureC.toStringAsFixed(1).replaceAll('.', ',');
    return Container(
      height: 108,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GrowColors.primary, width: 1.5),
        gradient: const LinearGradient(colors: [GrowColors.weatherStart, GrowColors.weatherEnd]),
      ),
      child: Stack(children: [
        const Positioned(left: 16, top: 12, child: Icon(GrowIcons.cloud, size: 58, color: Color(0xFF7FB3F0))),
        Positioned(
          left: 20,
          bottom: 8,
          child: Text(data.condition, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
        ),
        Positioned(
          right: 14,
          top: 6,
          left: 120,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: temp, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
              const TextSpan(text: '°C', style: TextStyle(fontSize: 10.5, color: GrowColors.textPrimary)),
            ])),
            Text(data.locationLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: GrowColors.textPrimary)),
            Text('${d.hour > 12 ? d.hour - 12 : d.hour} ${d.hour >= 12 ? 'pm' : 'am'} | ${days[d.weekday - 1]}, ${d.day}${th(d.day)} ${months[d.month - 1]}',
                style: const TextStyle(fontSize: 9, color: GrowColors.textPrimary)),
            const SizedBox(height: 6),
            const Text('View Details', style: TextStyle(color: GrowColors.weatherLink, fontSize: 11.5)),
          ]),
        ),
      ]),
    );
  }
}

/// Two-tone tile: coloured left block with round icon, white right side.
class IntelCard extends StatelessWidget {
  const IntelCard({super.key, required this.tint, required this.iconBg, required this.icon, required this.title, required this.value});
  final Color tint;
  final Color iconBg;
  final IconData icon;
  final String title;
  final String value;

  factory IntelCard.health(String v) => IntelCard(
      tint: GrowColors.healthTint, iconBg: GrowColors.healthIcon, icon: GrowIcons.satellite, title: 'Crop Health', value: v);
  factory IntelCard.yieldGrowth(String v) => IntelCard(
      tint: GrowColors.yieldTint, iconBg: GrowColors.yieldIcon, icon: GrowIcons.yieldGrowth, title: 'Yield & Growth', value: v);
  factory IntelCard.advisory(String v) => IntelCard(
      tint: GrowColors.advisoryTint, iconBg: GrowColors.advisoryIcon, icon: GrowIcons.advisory, title: 'Weather & Climate Advisory', value: v);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        height: 106,
        decoration: BoxDecoration(
          border: Border.all(color: tint.withValues(alpha: 0.6), width: 1.5),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(children: [
          Container(
            width: 92,
            color: tint,
            child: Center(
              child: CircleAvatar(radius: 30, backgroundColor: iconBg, child: Icon(icon, color: Colors.white, size: 24)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: GrowColors.sectionTitle)),
                const SizedBox(height: 8),
                Text(value, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: GrowColors.textPrimary)),
              ]),
            ),
          ),
        ]),
      );
}

class IntelligenceSection extends StatelessWidget {
  const IntelligenceSection({super.key, required this.future});
  final Future<PlotIntelligence> future;
  @override
  Widget build(BuildContext context) => FutureBuilder<PlotIntelligence>(
        future: future,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) {
            return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: GrowColors.green)));
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WeatherCard(data: d),
            IntelCard.health(d.cropHealthStatus == null ? 'No data avaliable' : '${d.cropHealthStatus} · NDVI ${d.ndvi!.toStringAsFixed(2)}'),
            IntelCard.yieldGrowth(d.expectedYieldKgPerAcre == null ? 'NO_DATA_FOUND' : '${d.expectedYieldKgPerAcre!.toStringAsFixed(0)} kg/acre · ${d.growthStage}'),
            IntelCard.advisory(d.weatherAdvisory ?? '--'),
          ]);
        },
      );
}
