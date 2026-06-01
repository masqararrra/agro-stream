import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrostream_mobile/data/repositories/agro_repository.dart';

// В реальном приложении baseUrl должен браться из конфига или --dart-define
final agroRepositoryProvider = Provider((ref) => AgroRepository(ref));

final cropsProvider = FutureProvider<List<String>>((ref) {
  final repo = ref.watch(agroRepositoryProvider);
  return repo.getCrops();
});

final historyProvider = FutureProvider<List<dynamic>>((ref) {
  final repo = ref.watch(agroRepositoryProvider);
  return repo.getHistory();
});

final fieldsProvider = FutureProvider<List<dynamic>>((ref) {
  final repo = ref.watch(agroRepositoryProvider);
  return repo.getMyFields().then((fields) => fields.map((f) => {
    'id': f.id,
    'name': f.name,
    'lat': f.lat,
    'lon': f.lon,
    'crop_type': f.cropType,
  }).toList());
});

final alertsProvider = FutureProvider<List<dynamic>>((ref) {
  final repo = ref.watch(agroRepositoryProvider);
  return repo.getAlerts();
});

final selectedCropProvider = StateProvider<String>((ref) => '');

final analysisResultProvider = StateProvider<Map<String, dynamic>?>((ref) => null);
