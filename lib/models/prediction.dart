class Prediction {
  const Prediction({
    required this.id,
    required this.zoneId,
    required this.targetTime,
    required this.predictedFree,
    required this.ratio,
    required this.level,
    required this.dataSource,
    this.vehicleType,
    this.modelVersion,
    this.isStale = false,
  });

  final int id;
  final int zoneId;
  final DateTime targetTime;
  final int predictedFree;
  final double ratio;
  final String level;
  final String dataSource;
  final String? vehicleType;
  final String? modelVersion;
  final bool isStale;

  factory Prediction.fromJson(Map<String, dynamic> j) => Prediction(
        id: (j['id'] as num).toInt(),
        zoneId: (j['zone_id'] as num).toInt(),
        targetTime: DateTime.parse(j['target_time'] as String),
        predictedFree: (j['predicted_free'] as num?)?.toInt() ?? 0,
        ratio: (j['ratio'] as num?)?.toDouble() ?? 0.5,
        level: j['level'] as String? ?? 'unknown',
        dataSource: j['data_source'] as String? ?? 'unknown',
        vehicleType: j['vehicle_type'] as String?,
        modelVersion: j['model_version'] as String?,
        // Backend emits both "stale" and "is_stale".
        isStale: (j['is_stale'] as bool?) ?? (j['stale'] as bool?) ?? false,
      );
}
