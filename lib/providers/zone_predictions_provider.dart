import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../models/observation.dart';
import '../models/prediction.dart';

/// Predictions for one zone on the arrival date. The backend accepts
/// `target_date` + `limit`; without it the default window can miss the day
/// the user actually asked about.
final zonePredictionsProvider = FutureProvider.family<List<Prediction>,
    ({int zoneId, DateTime arrival})>(
  (ref, args) async {
    final dio = ref.watch(dioProvider);
    final date = DateFormat('yyyy-MM-dd').format(args.arrival);
    final resp = await dio.get(
      '/zones/${args.zoneId}/predictions',
      queryParameters: {'target_date': date, 'limit': 100},
    );
    final data = resp.data as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>;
    return list
        .map((e) => Prediction.fromJson(e as Map<String, dynamic>))
        .toList();
  },
);

/// Latest real observation for a zone, if the backend has one.
final latestObservationProvider =
    FutureProvider.family<Observation?, int>((ref, zoneId) async {
  final dio = ref.watch(dioProvider);
  try {
    final resp = await dio.get('/zones/$zoneId/observations/latest');
    final data = resp.data as Map<String, dynamic>;
    final inner = data['data'] as Map<String, dynamic>?;
    if (inner == null) return null;
    return Observation.fromJson(inner);
  } on DioException {
    // 404 (no observation yet) and network errors both mean "nothing to show"
    // here; the forecast itself is the primary content of the screen.
    return null;
  }
});
