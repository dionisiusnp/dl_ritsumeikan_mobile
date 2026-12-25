import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../models/building.dart';
import '../models/campus.dart';
import '../models/zone.dart';

/// Shown when the API cannot be reached, so onboarding stays usable offline
/// with the default campus instead of blocking on an error screen.
const fallbackCampuses = [
  Campus(id: 1, name: 'Ritsumeikan University', timezone: 'Asia/Tokyo'),
];

/// Slots used when /app-settings cannot be reached. Matches the seeded
/// `time_slots` setting and avoids offering arrivals with no forecast rows.
const fallbackForecastSlots = ['07:30', '08:00', '08:30', '09:00', '09:30'];

final forecastSlotsProvider = FutureProvider<List<String>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final resp = await dio.get('/app-settings');
    final slots = (resp.data['data']['time_slots'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((s) => RegExp(r'^\d{2}:\d{2}$').hasMatch(s))
        .toList();
    if (slots != null && slots.isNotEmpty) {
      slots.sort();
      return slots;
    }
  } on DioException {
    // Fall through to the known seeded slots.
  }
  return fallbackForecastSlots;
});

final campusesProvider = FutureProvider<List<Campus>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final resp = await dio.get('/campuses');
    final data = resp.data as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>;
    return list
        .map((e) => Campus.fromJson(e as Map<String, dynamic>))
        .toList();
  } on DioException {
    return fallbackCampuses;
  }
});

final buildingsProvider = FutureProvider.family<List<Building>, int?>(
  (ref, campusId) async {
    if (campusId == null) return const [];
    final dio = ref.watch(dioProvider);
    try {
      final resp = await dio.get(
        '/buildings',
        queryParameters: {'campus_id': campusId},
      );
      final data = resp.data as Map<String, dynamic>;
      final list = data['data'] as List<dynamic>;
      return list
          .map((e) => Building.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException {
      return const [];
    }
  },
);

final zonesProvider = FutureProvider.family<List<Zone>,
    ({int? campusId, String vehicleType})>(
  (ref, args) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get(
      '/zones',
      queryParameters: {
        if (args.campusId != null) 'campus_id': args.campusId,
        'vehicle_type': args.vehicleType,
      },
    );
    final data = resp.data as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>;
    return list
        .map((e) => Zone.fromJson(e as Map<String, dynamic>))
        .toList();
  },
);
