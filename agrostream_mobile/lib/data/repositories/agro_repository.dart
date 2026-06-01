import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/field_model.dart';
import '../../features/auth/providers/auth_provider.dart';

class AgroRepository {
  final String baseUrl = "http://127.0.0.1:8000/api/v1";
  final Ref _ref;

  AgroRepository(this._ref);
  
  Future<List<String>> getCrops() async {
    final response = await http.get(Uri.parse("$baseUrl/crops"), headers: _headers);
    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<String>();
    }
    return ["Пшеница", "Хлопок"];
  }

  Future<List<dynamic>> getAlerts() async {
    final response = await http.get(Uri.parse("$baseUrl/alerts"), headers: _headers);
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Map<String, String> get _headers {
    final token = _ref.read(authProvider).token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> analyzeField(double lat, double lon, String crop) async {
    final response = await http.post(
      Uri.parse("$baseUrl/analyze"),
      headers: _headers,
      body: jsonEncode({
        "lat": lat,
        "lon": lon,
        "crop_type": crop,
      }),
    );
    
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception("Ошибка анализа: ${response.body}");
  }

  Future<Map<String, dynamic>> getAnalytics(double lat, double lon) async {
    final response = await http.get(
      Uri.parse("$baseUrl/analytics?lat=$lat&lon=$lon"),
      headers: _headers,
    );
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception("Ошибка получения аналитики");
  }

  Future<List<dynamic>> getHistory() async {
    final response = await http.get(
      Uri.parse("$baseUrl/history"),
      headers: _headers,
    );
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<void> saveField(String name, double lat, double lon, String crop) async {
    final response = await http.post(
      Uri.parse("$baseUrl/fields?name=$name"),
      headers: _headers,
      body: jsonEncode({
        "lat": lat,
        "lon": lon,
        "crop_type": crop,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception("Ошибка сохранения поля");
    }
  }

  Future<List<FieldModel>> getMyFields() async {
    final response = await http.get(
      Uri.parse("$baseUrl/fields"),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => FieldModel.fromJson(e)).toList();
    }
    return [];
  }

  // ── Журнал полива ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getIrrigationLogs() async {
    final response = await http.get(
      Uri.parse("$baseUrl/irrigation-logs"),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final List data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Future<Map<String, dynamic>> addIrrigationLog({
    required String date,
    String? timeOfDay,
    int? durationMinutes,
    String? fieldName,
    double? lat,
    double? lon,
    String? notes,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/irrigation-logs"),
      headers: _headers,
      body: jsonEncode({
        "date": date,
        if (timeOfDay != null) "time_of_day": timeOfDay,
        if (durationMinutes != null) "duration_minutes": durationMinutes,
        if (fieldName != null) "field_name": fieldName,
        if (lat != null) "lat": lat,
        if (lon != null) "lon": lon,
        if (notes != null) "notes": notes,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception("Ошибка добавления записи");
  }

  Future<void> deleteIrrigationLog(int id) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/irrigation-logs/$id"),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception("Ошибка удаления записи");
    }
  }

  Future<Map<String, dynamic>> getIrrigationPatternAnalysis() async {
    final response = await http.get(
      Uri.parse("$baseUrl/irrigation-logs/analysis"),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception("Ошибка анализа паттернов");
  }
}
