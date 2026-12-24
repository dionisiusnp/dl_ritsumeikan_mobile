class Zone {
  const Zone({
    required this.id,
    required this.code,
    required this.name,
    required this.capacity,
    required this.campusId,
    this.vehicleType = 'bicycle',
    this.lat,
    this.lng,
    this.capacitySource,
    this.capacityConfidence,
  });

  final int id;
  final String code;
  final String name;
  final int capacity;
  final int campusId;
  final String vehicleType;
  final double? lat;
  final double? lng;
  final String? capacitySource;
  final String? capacityConfidence;

  bool get hasEstimatedCapacity =>
      capacitySource != null && capacitySource != 'measured';

  factory Zone.fromJson(Map<String, dynamic> j) => Zone(
        id: (j['id'] as num).toInt(),
        code: j['code'] as String,
        name: j['name'] as String,
        capacity: (j['capacity'] as num?)?.toInt() ?? 0,
        campusId: (j['campus_id'] as num?)?.toInt() ?? 0,
        vehicleType: j['vehicle_type'] as String? ?? 'bicycle',
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        capacitySource: j['capacity_source'] as String?,
        capacityConfidence: j['capacity_confidence'] as String?,
      );
}
