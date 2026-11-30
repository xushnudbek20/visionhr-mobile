class OfficeLocation {
  const OfficeLocation(
      {required this.id,
      required this.latitude,
      required this.longitude,
      required this.radius});

  final int id;
  final double latitude;
  final double longitude;
  final double radius;

  static OfficeLocation? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = int.tryParse('${value['id']}');
    double? latitude;
    double? longitude;
    final coordinates = value['location'];
    if (coordinates is String && coordinates.contains(',')) {
      final parts = coordinates.split(',');
      if (parts.length == 2) {
        latitude = double.tryParse(parts[0].trim());
        longitude = double.tryParse(parts[1].trim());
      }
    }
    latitude ??= double.tryParse('${value['latitude']}');
    longitude ??= double.tryParse('${value['longitude']}');
    if (latitude == null || longitude == null || id == null) return null;
    if (latitude.abs() > 90 && longitude.abs() <= 90) {
      final original = latitude;
      latitude = longitude;
      longitude = original;
    }
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      return null;
    }
    final parsedRadius = double.tryParse('${value['radius']}');
    final radius =
        parsedRadius != null && parsedRadius.isFinite && parsedRadius > 0
            ? parsedRadius
            : 250.0;
    return OfficeLocation(
        id: id, latitude: latitude, longitude: longitude, radius: radius);
  }
}
