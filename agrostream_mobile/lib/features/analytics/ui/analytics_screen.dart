import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../main.dart'; // For AgroColors
import '../../../data/repositories/agro_repository.dart';
import '../../map/providers/map_providers.dart';

class AnalyticsScreen extends ConsumerWidget {
  final double lat;
  final double lon;
  const AnalyticsScreen({super.key, required this.lat, required this.lon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AgroColors.background,
      appBar: AppBar(
        title: const Text('АНАЛИТИКА ТРЕНДОВ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: ref.read(agroRepositoryProvider).getAnalytics(lat, lon),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
                _buildChartCard('ВЛАЖНОСТЬ ПОЧВЫ (0-7см)', data['soil_moisture'], Colors.blue, 0, 1),
                const SizedBox(height: 24),
                _buildChartCard('ИНДЕКС VPD ( kPa)', data['vpd'], AgroColors.accent, 0, 4),
                const SizedBox(height: 24),
                _buildChartCard('ИНСОЛЯЦИЯ (W/m2)', data['radiation'], AgroColors.primary, 0, 1000),
            ],
          );
        },
      ),
    );
  }

  Widget _buildChartCard(String title, List<dynamic> points, Color color, double min, double max) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: AgroTheme.cardShadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: min, maxY: max,
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: points.asMap().entries.map((e) => FlSpot(e.key.toDouble(), (e.value ?? 0).toDouble())).toList(),
                    isCurved: true,
                    color: color,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: color.withOpacity(0.1)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
