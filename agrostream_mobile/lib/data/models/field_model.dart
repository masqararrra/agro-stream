class FieldModel {
  final int? id;
  final String name;
  final double lat;
  final double lon;
  final String cropType;

  FieldModel({
    this.id,
    required this.name,
    required this.lat,
    required this.lon,
    required this.cropType,
  });

  factory FieldModel.fromJson(Map<String, dynamic> json) {
    return FieldModel(
      id: json['id'],
      name: json['name'],
      lat: json['lat'],
      lon: json['lon'],
      cropType: json['crop_type'] ?? 'Пшеница',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "lat": lat,
      "lon": lon,
      "crop_type": cropType,
    };
  }
}
