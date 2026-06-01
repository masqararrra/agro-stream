import 'package:flutter/material.dart';
import '../../../../main.dart';
import '../../../analytics/ui/analytics_screen.dart';

class AnalysisPanel extends StatelessWidget {
  final Map<String, dynamic> result;
  final VoidCallback onSave;
  final double lat;
  final double lon;

  const AnalysisPanel({
    super.key,
    required this.result,
    required this.onSave,
    required this.lat,
    required this.lon,
  });

  @override
  Widget build(BuildContext context) {
    final bool rec = result['recommend_irrigation'] ?? false;
    final String crop = result['crop_type']?.toString().toUpperCase() ?? 'УЧАСТОК';
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: rec 
            ? [AgroColors.danger, const Color(0xFFFF5252)] 
            : [AgroColors.primary, const Color(0xFF00C853)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (rec ? AgroColors.danger : AgroColors.primary).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(crop, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 11)),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.analytics_outlined, color: Colors.white, size: 20),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (context) => AnalyticsScreen(lat: lat, lon: lon),
                    )),
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_add_outlined, color: Colors.white, size: 20),
                    onPressed: onSave,
                  ),
                ],
              ),
            ],
          ),
          Text(
            rec ? 'НУЖЕН ПОЛИВ' : 'ПОЛИВ НЕ ТРЕБУЕТСЯ',
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Text(
            result['reasoning'] ?? 'Ожидание анализа...',
            style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
          ),
          if (result['ndvi'] != null) ...[
            const SizedBox(height: 16),
            _buildNdviIndicator(result['ndvi']),
          ],
        ],
      ),
    );
  }

  Widget _buildNdviIndicator(double value) {
    return Row(
      children: [
        const Text('NDVI:', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: Colors.white24,
            color: value > 0.6 ? Colors.lightGreenAccent : Colors.orangeAccent,
            minHeight: 4,
          ),
        ),
        const SizedBox(width: 8),
        Text(value.toStringAsFixed(2), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
