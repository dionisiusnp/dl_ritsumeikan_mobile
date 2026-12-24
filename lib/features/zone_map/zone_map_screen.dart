import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/recommendation_request.dart';
import '../../models/zone.dart';
import '../../providers/campus_providers.dart';

/// Schematic zone diagram for the selected campus/vehicle.
///
/// Zone coordinates in the backend are approximate campus-relative points,
/// so this is drawn as a labelled diagram normalized to the stored
/// coordinates — explicitly not a surveyed map.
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
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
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
                    'Schematic diagram from stored zone coordinates (not to scale). Tap a zone for its forecast.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 280,
                    width: double.infinity,
                    child: CustomPaint(painter: _ZoneDiagramPainter(zones)),
                  ),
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
                          '${zone.capacitySource != null && zone.capacitySource != 'measured' ? ' (estimated)' : ''}'
                          '${zone.lat != null ? ' · ${zone.lat!.toStringAsFixed(4)}, ${zone.lng!.toStringAsFixed(4)}' : ''}',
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

class _ZoneDiagramPainter extends CustomPainter {
  _ZoneDiagramPainter(this.zones);

  final List<Zone> zones;

  @override
  void paint(Canvas canvas, Size size) {
    final withCoords = zones.where((z) => z.lat != null && z.lng != null).toList();
    if (withCoords.isEmpty) return;

    final lats = withCoords.map((z) => z.lat!).toList();
    final lngs = withCoords.map((z) => z.lng!).toList();
    final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max);
    final minLng = lngs.reduce(math.min), maxLng = lngs.reduce(math.max);
    final latRange = (maxLat - minLat) == 0 ? 0.001 : (maxLat - minLat);
    final lngRange = (maxLng - minLng) == 0 ? 0.001 : (maxLng - minLng);

    final bounds = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(12)),
      Paint()..color = const Color(0xFFF3F4F6),
    );

    for (final zone in withCoords) {
      // Lat grows upward on a map; lng grows rightward.
      final x = bounds.left + ((zone.lng! - minLng) / lngRange) * bounds.width;
      final y = bounds.bottom - ((zone.lat! - minLat) / latRange) * bounds.height;
      final center = Offset(x, y);

      canvas.drawCircle(
        center,
        22,
        Paint()..color = const Color(0xFFA50021).withAlpha(38),
      );
      canvas.drawCircle(center, 16, Paint()..color = const Color(0xFFA50021));

      final textPainter = TextPainter(
        text: TextSpan(
          text: zone.code,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ZoneDiagramPainter oldDelegate) =>
      oldDelegate.zones != zones;
}
