class RecommendationResult {
  const RecommendationResult({
    required this.zones,
    this.recommendedZoneId,
    this.recommendedReason,
    this.avoidZoneId,
    this.avoidZoneCode,
    this.allFull = false,
    this.isStale = false,
    this.dataSource = 'model',
    this.message,
  });

  final List<ZonePrediction> zones;
  final int? recommendedZoneId;
  final String? recommendedReason;
  final int? avoidZoneId;
  final String? avoidZoneCode;
  final bool allFull;
  final bool isStale;
  final String dataSource;
  final String? message;

  factory RecommendationResult.fromJson(Map<String, dynamic> j) {
    final zones = (j['zones'] as List<dynamic>)
        .map((z) => ZonePrediction.fromJson(z as Map<String, dynamic>))
        .toList();

    final rec = j['recommended_zone'] as Map<String, dynamic>?;
    final avoid = j['avoid_zone'] as Map<String, dynamic>?;

    return RecommendationResult(
      zones: zones,
      recommendedZoneId: (rec?['id'] as num?)?.toInt(),
      recommendedReason: rec?['reason'] as String?,
      avoidZoneId: (avoid?['id'] as num?)?.toInt(),
      avoidZoneCode: avoid?['code'] as String?,
      allFull: rec == null && zones.isNotEmpty && zones.every((z) => z.level == 'high'),
      isStale: (j['stale'] as bool?) ?? (j['is_stale'] as bool?) ?? false,
      dataSource: j['data_source'] as String? ?? 'model',
      message: j['message'] as String?,
    );
  }
}

class ZonePrediction {
  const ZonePrediction({
    required this.id,
    required this.code,
    required this.name,
    required this.capacity,
    required this.predictedFree,
    required this.ratio,
    required this.level,
    this.walkMeters,
    this.campusId,
    this.vehicleType,
    this.capacitySource,
    this.capacityConfidence,
    this.dataSource,
  });

  final int id;
  final String code;
  final String name;
  final int capacity;
  final int predictedFree;
  final double ratio;
  final String level;
  final int? walkMeters;
  final int? campusId;
  final String? vehicleType;
  final String? capacitySource;
  final String? capacityConfidence;
  final String? dataSource;

  bool get isUnknown => level == 'unknown';
  bool get hasEstimatedCapacity =>
      capacitySource != null && capacitySource != 'measured';

  factory ZonePrediction.fromJson(Map<String, dynamic> j) => ZonePrediction(
        id: (j['id'] as num).toInt(),
        code: j['code'] as String,
        name: j['name'] as String,
        capacity: (j['capacity'] as num?)?.toInt() ?? 0,
        // Guard against null — can happen when data_source = 'unavailable'
        predictedFree: (j['predicted_free'] as num?)?.toInt() ?? 0,
        ratio: (j['ratio'] as num?)?.toDouble() ?? 0.5,
        level: j['level'] as String? ?? 'unknown',
        walkMeters: (j['walk_meters'] as num?)?.toInt(),
        campusId: (j['campus_id'] as num?)?.toInt(),
        vehicleType: j['vehicle_type'] as String?,
        capacitySource: j['capacity_source'] as String?,
        capacityConfidence: j['capacity_confidence'] as String?,
        dataSource: j['data_source'] as String?,
      );
}
