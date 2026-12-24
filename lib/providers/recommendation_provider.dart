import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../models/recommendation.dart';
import '../models/recommendation_request.dart';

final recommendationProvider =
    FutureProvider.family<RecommendationResult, RecommendationRequest>(
  (ref, query) async {
    final dio = ref.watch(dioProvider);

    try {
      final resp = await dio.get(
        '/predict/recommend',
        queryParameters: {
          // Send the instant with its UTC offset so the server does not have
          // to guess the device timezone.
          'target_time': query.arrival.toUtc().toIso8601String(),
          if (query.campusId != null) 'campus_id': query.campusId,
          'vehicle_type': query.vehicleType,
          if (query.buildingId != null) 'building_id': query.buildingId,
        },
      );
      return RecommendationResult.fromJson(resp.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      rethrow;
    }
  },
);

class NetworkException implements Exception {
  const NetworkException();
  @override
  String toString() => 'No connection';
}
