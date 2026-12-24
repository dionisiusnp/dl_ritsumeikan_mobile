import 'zone.dart';

class Campus {
  const Campus({
    required this.id,
    required this.name,
    this.timezone,
    this.lat,
    this.lng,
    this.zones = const [],
  });

  final int id;
  final String name;
  final String? timezone;
  final double? lat;
  final double? lng;
  final List<Zone> zones;

  /// Vehicle types actually configured for this campus (from its zones).
  Set<String> get vehicleTypes =>
      zones.map((z) => z.vehicleType).where((v) => v.isNotEmpty).toSet();

  factory Campus.fromJson(Map<String, dynamic> j) => Campus(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String,
        timezone: j['timezone'] as String?,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        zones: ((j['zones'] as List<dynamic>?) ?? const [])
            .map((e) => Zone.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
