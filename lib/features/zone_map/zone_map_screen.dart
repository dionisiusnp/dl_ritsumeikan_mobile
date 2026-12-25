import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme.dart';
import '../../models/recommendation_request.dart';
import '../../models/zone.dart';
import '../../providers/campus_providers.dart';

/// Real tile map (OpenStreetMap) of the zones for the selected
/// campus/vehicle. Markers show the stored zone coordinates; zones without
/// coordinates are listed below the map without a marker.
class ZoneMapScreen extends ConsumerWidget {
  const ZoneMapScreen({super.key, required this.query});

  final RecommendationRequest query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zonesAsync = ref.watch(
      zonesProvider((campusId: query.campusId, vehicleType: query.vehicleType)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Zone Map')),
      body: zonesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Could not load zones.\nCheck your connection and try again from Home.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ),
        ),
        data: (zones) => zones.isEmpty
            ? const Center(
                child: Text('No zones configured for this campus yet.',
                    style: TextStyle(color: Colors.black54)),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '${query.campusName ?? 'Campus'} · ${vehicleLabel(query.vehicleType)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Map tiles © OpenStreetMap contributors. Tap a marker or a zone below for its forecast.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  _ZoneTileMap(zones: zones, query: query),
                  const SizedBox(height: 12),
                  ...zones.map(
                    (zone) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFA50021).withAlpha(26),
                          foregroundColor: const Color(0xFFA50021),
                          child: Text(zone.code, style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        title: Text(zone.name),
                        subtitle: Text(
                          'Capacity ${zone.capacity}'
                          '${zone.hasEstimatedCapacity ? ' (estimated)' : ''}'
                          '${zone.lat != null ? ' · ${zone.lat!.toStringAsFixed(4)}, ${zone.lng!.toStringAsFixed(4)}' : ' · no coordinates stored'}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.go('/zones/${zone.id}', extra: query),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ZoneTileMap extends StatelessWidget {
  const _ZoneTileMap({required this.zones, required this.query});

  final List<Zone> zones;
  final RecommendationRequest query;

  @override
  Widget build(BuildContext context) {
    final withCoords = zones.where((z) => z.lat != null && z.lng != null).toList();
    if (withCoords.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'No zone coordinates stored yet — see the list below.',
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    final centerLat = withCoords.map((z) => z.lat!).reduce((a, b) => a + b) / withCoords.length;
    final centerLng = withCoords.map((z) => z.lng!).reduce((a, b) => a + b) / withCoords.length;

    return SizedBox(
      height: 340,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(centerLat, centerLng),
            initialZoom: withCoords.length == 1 ? 17 : 15,
            minZoom: 10,
            maxZoom: 19,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.aliriatech.bikepark',
            ),
            MarkerLayer(
              markers: withCoords
                  .map(
                    (zone) => Marker(
                      point: LatLng(zone.lat!, zone.lng!),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => context.go('/zones/${zone.id}', extra: query),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFA50021),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 4),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            zone.code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
