import 'package:go_router/go_router.dart';

import '../features/collector/collector_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/zone_detail/zone_detail_screen.dart';
import '../features/zone_map/zone_map_screen.dart';
import '../models/recommendation_request.dart';

/// Extracts the [RecommendationRequest] carried in `state.extra`, falling
/// back to a legacy bare [DateTime] extra. Returns null on deep links or
/// state restoration where no extra was supplied — callers must redirect
/// to onboarding instead of crashing on a cast.
RecommendationRequest? requestFromExtra(Object? extra) {
  if (extra is RecommendationRequest) return extra;
  if (extra is DateTime) return RecommendationRequest(arrival: extra);
  return null;
}

final appRouter = GoRouter(
  initialLocation: '/onboarding',
  redirect: (context, state) {
    final path = state.uri.path;
    if ((path == '/home' || path == '/map' || path.startsWith('/zones/')) &&
        requestFromExtra(state.extra) == null) {
      return '/onboarding';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (_, _) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (_, state) {
        final query = requestFromExtra(state.extra)!;
        return HomeScreen(query: query);
      },
    ),
    GoRoute(
      path: '/collector',
      builder: (_, _) => const CollectorScreen(),
    ),
    GoRoute(
      path: '/map',
      builder: (_, state) {
        final query = requestFromExtra(state.extra)!;
        return ZoneMapScreen(query: query);
      },
    ),
    GoRoute(
      path: '/zones/:id',
      builder: (_, state) {
        final zoneId = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
        final query = requestFromExtra(state.extra)!;
        return ZoneDetailScreen(zoneId: zoneId, query: query);
      },
    ),
  ],
);
