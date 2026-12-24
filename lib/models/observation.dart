/// Latest real observation for a zone (manual visual count or reviewed count).
class Observation {
  const Observation({
    required this.occupied,
    required this.free,
    this.vehicleType,
    this.countingMethod,
    this.isSynthetic = false,
    this.observedAt,
  });

  final int occupied;
  final int free;
  final String? vehicleType;
  final String? countingMethod;
  final bool isSynthetic;
  final DateTime? observedAt;

  factory Observation.fromJson(Map<String, dynamic> j) => Observation(
        occupied: (j['occupied'] as num?)?.toInt() ?? 0,
        free: (j['free'] as num?)?.toInt() ?? 0,
        vehicleType: j['vehicle_type'] as String?,
        countingMethod: j['counting_method'] as String?,
        isSynthetic: j['is_synthetic'] as bool? ?? false,
        observedAt: j['observed_at'] != null
            ? DateTime.tryParse(j['observed_at'].toString())
            : null,
      );
}
