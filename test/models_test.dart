import 'package:dl_ritsumeikan_mobile/models/building.dart';
import 'package:dl_ritsumeikan_mobile/models/campus.dart';
import 'package:dl_ritsumeikan_mobile/models/prediction.dart';
import 'package:dl_ritsumeikan_mobile/models/recommendation.dart';
import 'package:dl_ritsumeikan_mobile/models/recommendation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecommendationRequest', () {
    test('equality includes campus, vehicle, building and arrival', () {
      final a = RecommendationRequest(
        arrival: DateTime(2026, 12, 24, 9),
        campusId: 1,
        vehicleType: 'bicycle',
        buildingId: 3,
      );
      final b = RecommendationRequest(
        arrival: DateTime(2026, 12, 24, 9),
        campusId: 1,
        campusName: 'Ritsumeikan University',
        vehicleType: 'bicycle',
        buildingId: 3,
      );
      final otherVehicle = a.copyWith(vehicleType: 'motorcycle');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(otherVehicle)));
    });
  });

  group('Campus/Building/Zone parsing', () {
    test('campus exposes its vehicle types from zones', () {
      final campus = Campus.fromJson({
        'id': 2,
        'name': 'Telkom University',
        'timezone': 'Asia/Jakarta',
        'zones': [
          {
            'id': 9,
            'campus_id': 2,
            'code': 'A1',
            'name': 'Zone A1',
            'vehicle_type': 'motorcycle',
            'capacity': 180,
            'capacity_source': 'derived_from_observed_max',
          },
        ],
      });

      expect(campus.vehicleTypes, contains('motorcycle'));
      expect(campus.zones.single.hasEstimatedCapacity, isTrue);
    });

    test('zone without capacity source is not flagged estimated', () {
      final campus = Campus.fromJson({
        'id': 1,
        'name': 'Ritsumeikan University',
        'zones': [
          {
            'id': 1,
            'campus_id': 1,
            'code': 'A',
            'name': 'Zone A',
            'capacity': 280,
          },
        ],
      });

      expect(campus.zones.single.hasEstimatedCapacity, isFalse);
      expect(campus.zones.single.vehicleType, 'bicycle');
    });
  });

  group('Recommendation parsing', () {
    test('zone prediction carries provenance and capacity source', () {
      final result = RecommendationResult.fromJson({
        'zones': [
          {
            'id': 1,
            'code': 'A',
            'name': 'Classroom Block A',
            'campus_id': 1,
            'vehicle_type': 'bicycle',
            'capacity': 280,
            'capacity_source': 'visual_estimate',
            'capacity_confidence': 'medium',
            'predicted_free': 40,
            'ratio': 0.14,
            'level': 'med',
            'data_source': 'baseline',
            'walk_meters': 40,
          },
        ],
        'recommended_zone': {'id': 1, 'reason': 'best_ratio>=0.2'},
        'avoid_zone': null,
        'stale': false,
        'data_source': 'baseline',
        'message': null,
      });

      final zone = result.zones.single;
      expect(zone.vehicleType, 'bicycle');
      expect(zone.capacitySource, 'visual_estimate');
      expect(zone.dataSource, 'baseline');
      expect(zone.hasEstimatedCapacity, isTrue);
      expect(result.recommendedZoneId, 1);
    });
  });

  group('Prediction parsing', () {
    test('accepts stale alias and null counts', () {
      final prediction = Prediction.fromJson({
        'id': 1,
        'zone_id': 2,
        'target_time': '2026-12-24T09:00:00+09:00',
        'predicted_free': null,
        'ratio': null,
        'level': 'unknown',
        'data_source': 'unavailable',
        'vehicle_type': 'motorcycle',
        'stale': true,
      });

      expect(prediction.predictedFree, 0);
      expect(prediction.ratio, 0.5);
      expect(prediction.isStale, isTrue);
      expect(prediction.vehicleType, 'motorcycle');
    });
  });

  test('Building parses API shape', () {
    final building = Building.fromJson({
      'id': 5,
      'campus_id': 1,
      'name': 'Library',
      'lat': 34.8141,
      'lng': 135.5659,
    });
    expect(building.name, 'Library');
    expect(building.campusId, 1);
  });
}
