/// Immutable query that drives the recommendation and zone-map screens.
///
/// Carries the campus/vehicle scope chosen on onboarding so the backend can
/// scope zones to one campus (previously every campus was pooled together)
/// and, optionally, rank zones by walking distance to a destination building.
class RecommendationRequest {
  const RecommendationRequest({
    required this.arrival,
    this.campusId,
    this.campusName,
    this.campusTimezone,
    this.vehicleType = 'bicycle',
    this.buildingId,
    this.buildingName,
  });

  final DateTime arrival;
  final int? campusId;
  final String? campusName;
  final String? campusTimezone;
  final String vehicleType;
  final int? buildingId;
  final String? buildingName;

  RecommendationRequest copyWith({
    DateTime? arrival,
    int? campusId,
    String? campusName,
    String? campusTimezone,
    String? vehicleType,
    int? buildingId,
    String? buildingName,
  }) {
    return RecommendationRequest(
      arrival: arrival ?? this.arrival,
      campusId: campusId ?? this.campusId,
      campusName: campusName ?? this.campusName,
      campusTimezone: campusTimezone ?? this.campusTimezone,
      vehicleType: vehicleType ?? this.vehicleType,
      buildingId: buildingId ?? this.buildingId,
      buildingName: buildingName ?? this.buildingName,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RecommendationRequest &&
      other.arrival == arrival &&
      other.campusId == campusId &&
      other.campusTimezone == campusTimezone &&
      other.vehicleType == vehicleType &&
      other.buildingId == buildingId;

  @override
  int get hashCode =>
      Object.hash(arrival, campusId, campusTimezone, vehicleType, buildingId);
}
