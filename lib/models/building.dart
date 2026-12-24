class Building {
  const Building({
    required this.id,
    required this.campusId,
    required this.name,
    this.lat,
    this.lng,
  });

  final int id;
  final int campusId;
  final String name;
  final double? lat;
  final double? lng;

  factory Building.fromJson(Map<String, dynamic> j) => Building(
        id: (j['id'] as num).toInt(),
        campusId: (j['campus_id'] as num).toInt(),
        name: j['name'] as String,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
      );
}
